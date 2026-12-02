import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import {
  DEAL_STAGE_PROBABILITY,
  DealLossReason,
  DealStage,
  Paginated,
  isClosedStage,
} from '@crm/shared';
import { DataSource, Repository } from 'typeorm';
import { Deal } from './deal.entity';
import { CustomFieldsService } from '../custom-fields/custom-fields.service';
import { PipelinesService } from '../pipelines/pipelines.service';
import { NotificationsService } from '../notifications/notifications.service';
import { deleteRecordSatellites } from '../common/helpers/record-cleanup';
import { DealItemsService } from './deal-items.service';
import { DealStageHistory } from './deal-stage-history.entity';
import { CreateDealDto } from './dto/create-deal.dto';
import { UpdateDealDto } from './dto/update-deal.dto';
import { ChangeStageDto } from './dto/change-stage.dto';
import { QueryDealsDto } from './dto/query-deals.dto';
import { ClientsService } from '../clients/clients.service';
import { AuthUser } from '../common/decorators/current-user.decorator';
import {
  applyOwnerScope,
  canAccess,
  canSeeAll,
} from '../common/helpers/owner-scope';
import { applyTenantScope } from '../common/helpers/tenant-scope';
import { UsersService } from '../users/users.service';
import { paginate } from '../common/helpers/paginate';
import { assertVersionMatches } from '../common/helpers/optimistic-lock';

const SORTABLE = ['createdAt', 'amount', 'plannedClose', 'title', 'stage'];

@Injectable()
export class DealsService {
  private readonly logger = new Logger(DealsService.name);

  constructor(
    @InjectRepository(Deal)
    private readonly repo: Repository<Deal>,
    @InjectRepository(DealStageHistory)
    private readonly historyRepo: Repository<DealStageHistory>,
    private readonly clientsService: ClientsService,
    private readonly usersService: UsersService,
    private readonly dataSource: DataSource,
    private readonly itemsService: DealItemsService,
    private readonly notifications: NotificationsService,
    private readonly customFields: CustomFieldsService,
    private readonly pipelines: PipelinesService,
  ) {}

  private async notifyAssigned(deal: Deal, actor: AuthUser) {
    if (!deal.ownerUserId || deal.ownerUserId === actor.userId) return;
    await this.notifications.notify({
      organizationId: deal.organizationId,
      userId: deal.ownerUserId,
      type: 'assigned_deal',
      title: 'Вам назначена сделка',
      body: deal.title,
      link: `/deals/${deal.dealId}`,
      dedupeKey: `assigned-deal:${deal.dealId}:${deal.ownerUserId}`,
    });
  }

  async findAll(
    query: QueryDealsDto,
    user: AuthUser,
  ): Promise<Paginated<Deal>> {
    const qb = this.repo
      .createQueryBuilder('deal')
      .leftJoinAndSelect('deal.client', 'client')
      .leftJoinAndSelect('deal.owner', 'owner');

    applyTenantScope(qb, user, 'deal');
    applyOwnerScope(qb, user, 'deal');

    if (query.q) {
      qb.andWhere('(deal.title ILIKE :q OR client.name ILIKE :q)', {
        q: `%${query.q}%`,
      });
    }
    if (query.stage) {
      qb.andWhere('deal.stage = :stage', { stage: query.stage });
    }
    if (query.clientId) {
      qb.andWhere('deal.clientId = :clientId', { clientId: query.clientId });
    }
    if (query.pipelineId) {
      qb.andWhere(
        `(deal.pipeline_id = :pipelineId OR (deal.pipeline_id IS NULL AND EXISTS (
          SELECT 1 FROM pipelines pl WHERE pl.pipeline_id = :pipelineId
            AND pl.is_default AND pl.organization_id = deal.organization_id)))`,
        { pipelineId: query.pipelineId },
      );
    }
    if (query.favorite) {
      qb.andWhere(
        `EXISTS (SELECT 1 FROM favorites f WHERE f.entity_type = 'deal'
          AND f.entity_id = deal.dealId AND f.user_id = :favUser)`,
        { favUser: user.userId },
      );
    }
    if (query.ownerUserId) {
      qb.andWhere('deal.ownerUserId = :filterOwner', {
        filterOwner: query.ownerUserId,
      });
    }
    if (query.from) {
      qb.andWhere('deal.plannedClose >= :from', { from: query.from });
    }
    if (query.to) {
      qb.andWhere('deal.plannedClose <= :to', { to: query.to });
    }
    if (query.amountFrom !== undefined) {
      qb.andWhere('deal.amount >= :amountFrom', {
        amountFrom: query.amountFrom,
      });
    }
    if (query.amountTo !== undefined) {
      qb.andWhere('deal.amount <= :amountTo', { amountTo: query.amountTo });
    }

    return paginate(qb, query, 'deal', SORTABLE);
  }

  async findOne(dealId: number, user: AuthUser): Promise<Deal> {
    const deal = await this.repo.findOne({
      // Организация в условии выборки: чужая сделка неотличима от
      // несуществующей, иначе перебор идентификаторов раскрывает состав
      where: { dealId, organizationId: user.organizationId },
      relations: { client: true, owner: true },
    });
    if (!deal) {
      throw new NotFoundException('Сделка не найдена');
    }
    if (!canAccess(user, deal.ownerUserId)) {
      throw new ForbiddenException('Сделка закреплена за другим менеджером');
    }
    return deal;
  }

  /** История смены стадий по сделке (ТЗ п. 1.2.3). */
  async findHistory(
    dealId: number,
    user: AuthUser,
  ): Promise<DealStageHistory[]> {
    await this.findOne(dealId, user);
    return this.historyRepo.find({
      where: { dealId },
      relations: { changedByUser: true },
      order: { changedAt: 'ASC' },
    });
  }

  async create(dto: CreateDealDto, user: AuthUser): Promise<Deal> {
    // Сделку можно завести только по доступному клиенту
    await this.clientsService.findOne(dto.clientId, user);
    // Проверяется только то значение, которое будет применено
    if (canSeeAll(user)) {
      await this.assertOwnerInTenant(dto.ownerUserId, user);
    }
    const stage = dto.stage ?? DealStage.NEW;
    const pipeline = await this.pipelines.stagesFor(
      dto.pipelineId ?? null,
      user.organizationId,
    );
    if (!pipeline.stages.includes(stage))
      throw new BadRequestException('Этой стадии нет в выбранной воронке');

    const customValues = await this.customFields.normalize(
      'deal',
      user.organizationId,
      dto.customFields,
    );

    const created = await this.dataSource.transaction(async (manager) => {
      const deal = manager.getRepository(Deal).create({
        ...dto,
        customFields: customValues,
        pipelineId: pipeline.pipelineId,
        organizationId: user.organizationId,
        stage,
        probability: dto.probability ?? DEAL_STAGE_PROBABILITY[stage],
        closedAt: isClosedStage(stage) ? new Date() : null,
        ownerUserId: canSeeAll(user)
          ? (dto.ownerUserId ?? user.userId)
          : user.userId,
      });
      const saved = await manager.getRepository(Deal).save(deal);

      // Первая запись истории фиксирует стадию, с которой сделка заведена
      await manager.getRepository(DealStageHistory).save({
        organizationId: user.organizationId,
        dealId: saved.dealId,
        fromStage: null,
        toStage: stage,
        changedBy: user.userId,
      });

      return manager.getRepository(Deal).findOneOrFail({
        where: { dealId: saved.dealId },
        relations: { client: true, owner: true },
      });
    });
    // Уведомление только после фиксации: при откате транзакции оно
    // осталось бы ссылкой на сделку, которой нет
    await this.notifyAssigned(created, user).catch((error: unknown) =>
      // Сделка уже сохранена: сбой уведомления не должен превращаться в 500
      // и повторное создание такой же сделки
      this.logger.error('Не удалось создать уведомление о сделке', error),
    );
    return created;
  }

  async update(
    dealId: number,
    dto: UpdateDealDto,
    user: AuthUser,
  ): Promise<Deal> {
    const deal = await this.findOne(dealId, user);
    const { ownerUserId, version, customFields, ...rest } = dto;
    assertVersionMatches(deal.version, version, 'Сделка');
    deal.customFields = await this.customFields.normalize(
      'deal',
      user.organizationId,
      customFields,
      deal.customFields,
    );
    if (
      rest.amount !== undefined &&
      rest.amount !== deal.amount &&
      (await this.itemsService.hasItems(dealId, user.organizationId))
    )
      throw new BadRequestException(
        'Сумма рассчитывается по составу сделки. Измените позиции',
      );
    const { pipelineId, ...fields } = rest;
    if (pipelineId !== undefined) {
      const target = await this.pipelines.stagesFor(
        pipelineId,
        user.organizationId,
      );
      if (!target.stages.includes(deal.stage))
        throw new BadRequestException(
          'Стадии сделки нет в выбранной воронке. Сначала переведите сделку на стадию, которая в ней есть',
        );
      deal.pipelineId = target.pipelineId;
    }
    Object.assign(deal, fields);
    if (ownerUserId !== undefined && canSeeAll(user)) {
      await this.assertOwnerInTenant(ownerUserId, user);
      const changed = deal.ownerUserId !== ownerUserId;
      deal.ownerUserId = ownerUserId;
      await this.repo.save(deal);
      if (changed) await this.notifyAssigned(deal, user);
      return this.findOne(dealId, user);
    }
    await this.repo.save(deal);
    return this.findOne(dealId, user);
  }

  /**
   * Смена стадии: обновление сделки и запись в историю выполняются
   * в одной транзакции, иначе история разъедется с текущим состоянием.
   */
  async changeStage(
    dealId: number,
    dto: ChangeStageDto,
    user: AuthUser,
  ): Promise<Deal> {
    const { stage } = dto;
    const loss = this.resolveLossReason(dto);
    // Права проверяются до транзакции: чужую сделку блокировать незачем
    const current = await this.findOne(dealId, user);
    const pipeline = await this.pipelines.stagesFor(
      current.pipelineId,
      user.organizationId,
    );
    if (!pipeline.stages.includes(stage))
      throw new BadRequestException('Этой стадии нет в воронке сделки');

    return this.dataSource.transaction(async (manager) => {
      /**
       * Строка блокируется на запись, и текущая стадия читается уже внутри
       * транзакции. Иначе два параллельных перевода (двойной клик в канбане,
       * два открытых окна) читали одну и ту же исходную стадию, оба проходили
       * проверку и писали в историю по записи — история переставала отражать
       * действительную последовательность переходов.
       */
      const deal = await manager.getRepository(Deal).findOneOrFail({
        where: { dealId },
        lock: { mode: 'pessimistic_write' },
      });

      if (deal.stage === stage) {
        throw new BadRequestException('Сделка уже находится на этой стадии');
      }
      const fromStage = deal.stage;

      deal.stage = stage;
      deal.probability = DEAL_STAGE_PROBABILITY[stage];
      // Переход на терминальную стадию фиксирует дату закрытия,
      // возврат в работу — снимает её
      deal.closedAt = isClosedStage(stage) ? new Date() : null;
      // Причина относится только к проигрышу: при любом другом переходе
      // она снимается, иначе отчёт считал бы причины у сделок,
      // закрытых выигрышем или вернувшихся в работу
      deal.lossReason = loss.reason;
      deal.lossComment = loss.comment;
      await manager.getRepository(Deal).save(deal);

      await manager.getRepository(DealStageHistory).save({
        organizationId: user.organizationId,
        dealId,
        fromStage,
        toStage: stage,
        changedBy: user.userId,
      });

      // NOTIFY внутри транзакции уходит подписчикам только после коммита:
      // откатившаяся смена стадии событие не создаёт (слушает worker/)
      await manager.query('SELECT pg_notify($1, $2)', [
        'deal_stage_changed',
        JSON.stringify({
          dealId,
          organizationId: user.organizationId,
          fromStage,
          toStage: stage,
          changedBy: user.userId,
        }),
      ]);

      return manager.getRepository(Deal).findOneOrFail({
        where: { dealId },
        relations: { client: true, owner: true },
      });
    });
  }

  /**
   * Удаление сделки.
   *
   * По каскаду уносятся коммерческие предложения, активности и вся история
   * стадий — то есть ровно те данные, ради которых история и ведётся.
   * Поэтому сначала сообщаем состав потерь и удаляем только при явном
   * подтверждении (force).
   */
  async remove(
    dealId: number,
    user: AuthUser,
    force = false,
  ): Promise<{ success: true }> {
    const deal = await this.findOne(dealId, user);

    if (!force) {
      const dependents = await this.countDependents(dealId);
      if (dependents.offers > 0 || dependents.activities > 0) {
        throw new ConflictException({
          message:
            'Вместе со сделкой будут удалены связанные записи и история стадий. ' +
            'Повторите удаление с подтверждением',
          dependents,
        });
      }
    }

    await this.repo.remove(deal);
    await deleteRecordSatellites(this.repo.manager, 'deal', dealId);
    return { success: true };
  }

  /**
   * Причина проигрыша по данным перехода.
   *
   * Проигрыш без причины — это потерянная информация: разбирать
   * проигрыши потом не по чему, а отчёт показывает «не указано» у
   * половины сделок. Поэтому причина обязательна, а для «другого»
   * обязательно и пояснение — иначе «другое» становится свалкой.
   */
  private resolveLossReason(dto: ChangeStageDto): {
    reason: DealLossReason | null;
    comment: string | null;
  } {
    if (dto.stage !== DealStage.LOST) {
      return { reason: null, comment: null };
    }
    if (!dto.lossReason) {
      throw new BadRequestException(
        'Укажите причину проигрыша: без неё разбирать проигранные сделки не по чему',
      );
    }
    const comment = dto.lossComment?.trim() ?? '';
    if (dto.lossReason === DealLossReason.OTHER && comment.length === 0) {
      throw new BadRequestException('Для причины «другое» укажите пояснение');
    }
    return {
      reason: dto.lossReason,
      comment: comment.length > 0 ? comment : null,
    };
  }

  /** Ответственный должен работать в той же организации. */
  private async assertOwnerInTenant(
    ownerUserId: number | null | undefined,
    user: AuthUser,
  ): Promise<void> {
    if (ownerUserId === null || ownerUserId === undefined) return;
    const exists = await this.usersService.existsInOrganization(
      ownerUserId,
      user.organizationId,
    );
    if (!exists) {
      throw new BadRequestException(
        'Ответственный не найден в вашей организации',
      );
    }
  }

  /** Сколько записей будет затронуто удалением сделки. */
  private async countDependents(
    dealId: number,
  ): Promise<{ offers: number; activities: number; stageHistory: number }> {
    const [offers, activities, stageHistory] = await Promise.all([
      this.repo.manager.count('commercial_offers', {
        where: { dealId },
      } as never),
      this.repo.manager.count('activities', { where: { dealId } } as never),
      this.historyRepo.count({ where: { dealId } }),
    ]);
    return { offers, activities, stageHistory };
  }
}

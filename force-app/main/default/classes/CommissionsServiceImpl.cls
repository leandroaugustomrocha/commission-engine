public inherited sharing class CommissionsServiceImpl implements ICommissionsService {
  public void calculateForOpportunities(Set<Id> opportunityIds) {
    if (opportunityIds == null || opportunityIds.isEmpty()) {
      return;
    }
    // Idempotent: an opportunity that still has an active commission is not paid twice
    Set<Id> toCalculate = opportunityIds.clone();
    toCalculate.removeAll(
      ledgerFor(opportunityIds).opportunitiesWithActiveCommission()
    );
    if (toCalculate.isEmpty()) {
      return;
    }
    fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();

    List<Opportunity> opps = OpportunitiesSelector.newInstance()
      .selectWonById(toCalculate);

    Set<Id> sellerIds = new Set<Id>();
    for (Opportunity opp : opps) {
      sellerIds.add(opp.OwnerId);
    }
    List<Plan_Assignment__c> assignments = PlanAssignmentsSelector.newInstance()
      .selectBySellerIds(sellerIds);

    Set<Id> planIds = new Set<Id>();
    for (Plan_Assignment__c assignment : assignments) {
      planIds.add(assignment.Commission_Plan__c);
    }
    List<Commission_Rule__c> rules = CommissionRulesSelector.newInstance()
      .selectByPlanIds(planIds);

    for (
      Commission__c commission : new CommissionCalculator(assignments, rules)
        .calculate(opps)
    ) {
      uow.registerNew(commission);
    }
    uow.commitWork();
  }

  public void reverseForOpportunities(Set<Id> opportunityIds) {
    if (opportunityIds == null || opportunityIds.isEmpty()) {
      return;
    }
    fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();
    for (
      Commission__c reversal : ledgerFor(opportunityIds)
        .buildReversals(opportunityIds, Date.today())
    ) {
      uow.registerNew(reversal);
    }
    uow.commitWork();
  }

  // Read-only: runs the real calculator on an in-memory opportunity and never touches the Unit of Work
  public CommissionSimulation simulate(
    Id sellerId,
    Decimal amount,
    Date closeDate
  ) {
    if (amount == null || amount <= 0) {
      throw new CommissionsService.CommissionsServiceException(
        'Informe um valor maior que zero.'
      );
    }
    if (closeDate == null) {
      throw new CommissionsService.CommissionsServiceException(
        'Informe a data de fechamento.'
      );
    }
    Opportunity opp = new Opportunity(
      OwnerId = sellerId,
      Amount = amount,
      CloseDate = closeDate
    );

    List<Plan_Assignment__c> assignments = PlanAssignmentsSelector.newInstance()
      .selectBySellerIds(new Set<Id>{ sellerId });
    Set<Id> planIds = new Set<Id>();
    for (Plan_Assignment__c assignment : assignments) {
      planIds.add(assignment.Commission_Plan__c);
    }
    List<Commission_Rule__c> rules = CommissionRulesSelector.newInstance()
      .selectByPlanIds(planIds);

    CommissionCalculator calculator = new CommissionCalculator(
      assignments,
      rules
    );
    List<Commission__c> commissions = calculator.calculate(
      new List<Opportunity>{ opp }
    );

    CommissionSimulation result = new CommissionSimulation();
    result.hasCommission = !commissions.isEmpty();
    if (result.hasCommission) {
      Commission__c commission = commissions[0];
      Commission_Rule__c rule = new Map<Id, Commission_Rule__c>(rules)
        .get(commission.Commission_Rule__c);
      result.amount = commission.Amount__c;
      result.rate = commission.Rate__c;
      result.minAmount = rule.Min_Amount__c;
      result.maxAmount = rule.Max_Amount__c;
    } else if (calculator.currentAssignment(opp) == null) {
      result.message = 'Você não tem plano de comissão vigente nessa data.';
    } else {
      result.message = 'Esse valor não gera comissão nas faixas do seu plano.';
    }
    return result;
  }

  private static CommissionLedger ledgerFor(Set<Id> opportunityIds) {
    return new CommissionLedger(
      CommissionsSelector.newInstance().selectByOpportunityIds(opportunityIds)
    );
  }
}

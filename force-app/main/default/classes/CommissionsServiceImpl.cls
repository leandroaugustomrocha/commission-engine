public inherited sharing class CommissionsServiceImpl implements ICommissionsService {
    public void calculateForOpportunities(Set<Id> opportunityIds) {
        if (opportunityIds == null || opportunityIds.isEmpty()) {
            return;
        }
        // Idempotent: an opportunity that still has an active commission is not paid twice
        Set<Id> toCalculate = opportunityIds.clone();
        toCalculate.removeAll(ledgerFor(opportunityIds).opportunitiesWithActiveCommission());
        if (toCalculate.isEmpty()) {
            return;
        }
        fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();

        List<Opportunity> opps = OpportunitiesSelector.newInstance().selectWonById(toCalculate);

        Set<Id> sellerIds = new Set<Id>();
        for (Opportunity opp : opps) {
            sellerIds.add(opp.OwnerId);
        }
        List<Plan_Assignment__c> assignments = PlanAssignmentsSelector.newInstance().selectBySellerIds(sellerIds);

        Set<Id> planIds = new Set<Id>();
        for (Plan_Assignment__c assignment : assignments) {
            planIds.add(assignment.Commission_Plan__c);
        }
        List<Commission_Rule__c> rules = CommissionRulesSelector.newInstance().selectByPlanIds(planIds);

        for (Commission__c commission : new CommissionCalculator(assignments, rules).calculate(opps)) {
            uow.registerNew(commission);
        }
        uow.commitWork();
    }

    public void reverseForOpportunities(Set<Id> opportunityIds) {
        if (opportunityIds == null || opportunityIds.isEmpty()) {
            return;
        }
        fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();
        for (Commission__c reversal : ledgerFor(opportunityIds).buildReversals(opportunityIds)) {
            uow.registerNew(reversal);
        }
        uow.commitWork();
    }

    private static CommissionLedger ledgerFor(Set<Id> opportunityIds) {
        return new CommissionLedger(CommissionsSelector.newInstance().selectByOpportunityIds(opportunityIds));
    }
}

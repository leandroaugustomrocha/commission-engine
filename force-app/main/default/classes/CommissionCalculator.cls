public inherited sharing class CommissionCalculator {
    private final Map<Id, List<Plan_Assignment__c>> assignmentsBySeller = new Map<Id, List<Plan_Assignment__c>>();
    private final Map<Id, List<Commission_Rule__c>> rulesByPlan = new Map<Id, List<Commission_Rule__c>>();

    public CommissionCalculator(List<Plan_Assignment__c> assignments, List<Commission_Rule__c> rules) {
        for (Plan_Assignment__c assignment : assignments) {
            if (!assignmentsBySeller.containsKey(assignment.Seller__c)) {
                assignmentsBySeller.put(assignment.Seller__c, new List<Plan_Assignment__c>());
            }
            assignmentsBySeller.get(assignment.Seller__c).add(assignment);
        }
        for (Commission_Rule__c rule : rules) {
            if (!rulesByPlan.containsKey(rule.Commission_Plan__c)) {
                rulesByPlan.put(rule.Commission_Plan__c, new List<Commission_Rule__c>());
            }
            rulesByPlan.get(rule.Commission_Plan__c).add(rule);
        }
    }

    public List<Commission__c> calculate(List<Opportunity> opportunities) {
        List<Commission__c> commissions = new List<Commission__c>();
        for (Opportunity opp : opportunities) {
            if (opp.Amount == null || opp.Amount == 0) {
                continue;
            }
            Plan_Assignment__c assignment = currentAssignment(opp);
            Commission_Rule__c rule = assignment == null ? null : matchingRule(assignment.Commission_Plan__c, opp.Amount);
            Decimal amount = rule == null ? null : (opp.Amount * rule.Rate__c / 100).setScale(2, RoundingMode.HALF_UP);
            // A 0% band (or a negative opportunity amount) earns nothing; Commissions rejects non-positive commissions
            if (amount == null || amount <= 0) {
                continue;
            }
            commissions.add(new Commission__c(
                Opportunity__c = opp.Id,
                Seller__c = opp.OwnerId,
                OwnerId = opp.OwnerId,
                Commission_Rule__c = rule.Id,
                Base_Amount__c = opp.Amount,
                Rate__c = rule.Rate__c,
                Amount__c = amount,
                Type__c = 'Commission',
                Status__c = 'Calculated'
            ));
        }
        return commissions;
    }

    // Latest Start_Date__c wins when more than one assignment covers the close date
    private Plan_Assignment__c currentAssignment(Opportunity opp) {
        Plan_Assignment__c current;
        for (Plan_Assignment__c assignment : assignmentsBySeller.get(opp.OwnerId) ?? new List<Plan_Assignment__c>()) {
            Boolean inForce = assignment.Start_Date__c != null
                && assignment.Start_Date__c <= opp.CloseDate
                && (assignment.End_Date__c == null || opp.CloseDate <= assignment.End_Date__c);
            if (inForce && (current == null || assignment.Start_Date__c > current.Start_Date__c)) {
                current = assignment;
            }
        }
        return current;
    }

    // Rules arrive ordered by Min_Amount__c; the first band containing the amount wins
    private Commission_Rule__c matchingRule(Id planId, Decimal amount) {
        for (Commission_Rule__c rule : rulesByPlan.get(planId) ?? new List<Commission_Rule__c>()) {
            if (rule.Rate__c != null
                && (rule.Min_Amount__c == null || rule.Min_Amount__c <= amount)
                && (rule.Max_Amount__c == null || amount < rule.Max_Amount__c)) {
                return rule;
            }
        }
        return null;
    }
}

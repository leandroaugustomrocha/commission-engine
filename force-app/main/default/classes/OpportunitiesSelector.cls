public inherited sharing class OpportunitiesSelector extends fflib_SObjectSelector implements IOpportunitiesSelector {
    public static IOpportunitiesSelector newInstance() {
        return (IOpportunitiesSelector) Application.Selector.newInstance(Opportunity.SObjectType);
    }

    public override List<Schema.SObjectField> getSObjectFieldList() {
        return new List<Schema.SObjectField>{
            Opportunity.Id,
            Opportunity.Name,
            Opportunity.Amount,
            Opportunity.OwnerId,
            Opportunity.CloseDate,
            Opportunity.StageName,
            Opportunity.IsWon
        };
    }

    public override Schema.SObjectType getSObjectType() {
        return Opportunity.SObjectType;
    }

    public List<Opportunity> selectById(Set<Id> ids) {
        return (List<Opportunity>) selectSObjectsById(ids);
    }

    public List<Opportunity> selectWonById(Set<Id> ids) {
        return (List<Opportunity>) Database.query(
            newQueryFactory().setCondition('Id IN :ids AND IsWon = true').toSOQL()
        );
    }
}

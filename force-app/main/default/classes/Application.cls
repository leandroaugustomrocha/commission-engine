public with sharing class Application {
  public static final fflib_Application.UnitOfWorkFactory UnitOfWork = new fflib_Application.UnitOfWorkFactory(
    new List<SObjectType>{
      Commission_Plan__c.SObjectType,
      Commission_Rule__c.SObjectType,
      Plan_Assignment__c.SObjectType,
      Payout_Batch__c.SObjectType,
      Commission__c.SObjectType,
      Integration_Log__c.SObjectType
    }
  );

  public static final fflib_Application.SelectorFactory Selector = new fflib_Application.SelectorFactory(
    new Map<SObjectType, Type>{
      Opportunity.SObjectType => OpportunitiesSelector.class,
      Plan_Assignment__c.SObjectType => PlanAssignmentsSelector.class,
      Commission_Rule__c.SObjectType => CommissionRulesSelector.class,
      Commission__c.SObjectType => CommissionsSelector.class,
      Payout_Batch__c.SObjectType => PayoutBatchesSelector.class
    }
  );

  public static final fflib_Application.DomainFactory Domain = new fflib_Application.DomainFactory(
    Application.Selector,
    new Map<SObjectType, Type>{
      Opportunity.SObjectType => Opportunities.Constructor.class,
      Commission_Rule__c.SObjectType => CommissionRules.Constructor.class,
      Plan_Assignment__c.SObjectType => PlanAssignments.Constructor.class,
      Commission__c.SObjectType => Commissions.Constructor.class,
      Payout_Batch__c.SObjectType => PayoutBatches.Constructor.class
    }
  );

  public static final fflib_Application.ServiceFactory Service = new fflib_Application.ServiceFactory(
    new Map<Type, Type>{
      ICommissionsService.class => CommissionsServiceImpl.class,
      IPayoutService.class => PayoutServiceImpl.class,
      IErpPayoutClient.class => ErpPayoutClientImpl.class
    }
  );
}

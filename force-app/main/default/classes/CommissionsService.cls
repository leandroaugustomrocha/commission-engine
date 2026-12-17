public with sharing class CommissionsService {
    public static void calculateForOpportunities(Set<Id> opportunityIds) {
        service().calculateForOpportunities(opportunityIds);
    }

    public static void reverseForOpportunities(Set<Id> opportunityIds) {
        service().reverseForOpportunities(opportunityIds);
    }

    private static ICommissionsService service() {
        return (ICommissionsService) Application.Service.newInstance(ICommissionsService.class);
    }
}

public with sharing class CommissionsService {
    public static void calculateForOpportunities(Set<Id> opportunityIds) {
        service().calculateForOpportunities(opportunityIds);
    }

    private static ICommissionsService service() {
        return (ICommissionsService) Application.Service.newInstance(ICommissionsService.class);
    }
}

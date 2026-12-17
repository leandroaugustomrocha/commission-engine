// Plano ativo desde o mês passado
Commission_Plan__c plan = new Commission_Plan__c(
    Name = 'Plano Demo 2026',
    Active__c = true,
    Start_Date__c = Date.today().addMonths(-1),
    Period_Type__c = 'Monthly'
);
insert plan;

// Duas faixas semiabertas: [0, 1000) a 3% e [1000, ∞) a 5%
insert new List<Commission_Rule__c>{
    new Commission_Rule__c(Commission_Plan__c = plan.Id, Calculation_Base__c = 'Amount',
        Min_Amount__c = 0, Max_Amount__c = 1000, Rate__c = 3),
    new Commission_Rule__c(Commission_Plan__c = plan.Id, Calculation_Base__c = 'Amount',
        Min_Amount__c = 1000, Rate__c = 5)
};

// Você é o vendedor
insert new Plan_Assignment__c(
    Commission_Plan__c = plan.Id,
    Seller__c = UserInfo.getUserId(),
    Start_Date__c = Date.today().addMonths(-1)
);

// Oportunidade ainda ABERTA: você vai ganhá-la pela tela
Opportunity opp = new Opportunity(
    Name = 'Demo - Cliente ACME',
    StageName = 'Prospecting',
    CloseDate = Date.today(),
    Amount = 1000
);
insert opp;
System.debug('DEMO_OPP_ID=' + opp.Id);
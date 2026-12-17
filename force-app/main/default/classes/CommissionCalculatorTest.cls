@IsTest
private class CommissionCalculatorTest {
  private static final Id SELLER = fflib_IDGenerator.generate(User.SObjectType);
  private static final Id PLAN = fflib_IDGenerator.generate(
    Commission_Plan__c.SObjectType
  );
  private static final Date CLOSE_DATE = Date.newInstance(2026, 6, 15);

  @IsTest
  static void calculate_200OpportunitiesInRange_200Commissions() {
    List<Commission_Rule__c> rules = twoBands();
    List<Opportunity> opps = new List<Opportunity>();
    for (Integer i = 0; i < 200; i++) {
      opps.add(opp(500));
    }

    List<Commission__c> result = new CommissionCalculator(
        currentAssignments(),
        rules
      )
      .calculate(opps);

    Assert.areEqual(
      200,
      result.size(),
      'One commission per opportunity expected'
    );
    for (Integer i = 0; i < result.size(); i++) {
      Commission__c c = result[i];
      Assert.areEqual(opps[i].Id, c.Opportunity__c, 'Opportunity__c');
      Assert.areEqual(SELLER, c.Seller__c, 'Seller__c');
      Assert.areEqual(SELLER, c.OwnerId, 'OwnerId');
      Assert.areEqual(rules[0].Id, c.Commission_Rule__c, 'Commission_Rule__c');
      Assert.areEqual(500, c.Base_Amount__c, 'Base_Amount__c');
      Assert.areEqual(5, c.Rate__c, 'Rate__c');
      Assert.areEqual(25.00, c.Amount__c, 'Amount__c');
      Assert.areEqual('Calculated', c.Status__c, 'Status__c');
      Assert.areEqual('Commission', c.Type__c, 'Type__c');
      Assert.areEqual(
        CLOSE_DATE,
        c.Entry_Date__c,
        'Entry_Date__c is the close date'
      );
    }
  }

  @IsTest
  static void calculate_amountAtMin_includedInBand() {
    List<Commission__c> result = calculateOne(
      currentAssignments(),
      new List<Commission_Rule__c>{ rule(PLAN, 100, 1000, 5) },
      100
    );

    Assert.areEqual(1, result.size(), 'Amount equal to Min must be included');
    Assert.areEqual(5.00, result[0].Amount__c, 'Amount__c');
  }

  @IsTest
  static void calculate_amountBelowFirstRange_returnsNoCommission() {
    List<Commission__c> result = calculateOne(
      currentAssignments(),
      new List<Commission_Rule__c>{ rule(PLAN, 1000, null, 5) },
      500
    );

    Assert.isTrue(
      result.isEmpty(),
      'Amount below the first band must not generate a commission'
    );
  }

  @IsTest
  static void calculate_zeroRateBand_returnsNoCommission() {
    List<Commission__c> result = calculateOne(
      currentAssignments(),
      new List<Commission_Rule__c>{ rule(PLAN, 0, null, 0) },
      1000
    );

    Assert.isTrue(
      result.isEmpty(),
      'A 0% band earns nothing, so no commission entry is created'
    );
  }

  @IsTest
  static void calculate_amountAtMax_fallsInNextBand() {
    List<Commission__c> result = calculateOne(
      currentAssignments(),
      twoBands(),
      1000
    );

    Assert.areEqual(
      10,
      result[0].Rate__c,
      'Amount equal to Max must fall in the next band'
    );
    Assert.areEqual(100.00, result[0].Amount__c, 'Amount__c');
  }

  @IsTest
  static void calculate_emptyMax_openBand() {
    List<Commission__c> result = calculateOne(
      currentAssignments(),
      twoBands(),
      1000000
    );

    Assert.areEqual(
      10,
      result[0].Rate__c,
      'Band without Max must be open-ended'
    );
    Assert.areEqual(100000.00, result[0].Amount__c, 'Amount__c');
  }

  @IsTest
  static void calculate_noAssignment_noCommission() {
    Assert.isTrue(
      calculateOne(new List<Plan_Assignment__c>(), twoBands(), 500).isEmpty(),
      'Seller without assignment must not get a commission'
    );
  }

  @IsTest
  static void calculate_expiredAssignment_noCommission() {
    List<Plan_Assignment__c> expired = new List<Plan_Assignment__c>{
      assignment(
        PLAN,
        Date.newInstance(2025, 1, 1),
        Date.newInstance(2025, 12, 31)
      )
    };

    Assert.isTrue(
      calculateOne(expired, twoBands(), 500).isEmpty(),
      'Assignment ended before the close date must not apply'
    );
  }

  @IsTest
  static void calculate_twoCurrentAssignments_usesLatestStart() {
    Id olderPlan = fflib_IDGenerator.generate(Commission_Plan__c.SObjectType);
    Id newerPlan = fflib_IDGenerator.generate(Commission_Plan__c.SObjectType);
    Commission_Rule__c newerRule = rule(newerPlan, 0, null, 8);
    // Newer assignment listed first so a "last one wins" bug would fail
    List<Plan_Assignment__c> assignments = new List<Plan_Assignment__c>{
      assignment(newerPlan, Date.newInstance(2026, 3, 1), null),
      assignment(olderPlan, Date.newInstance(2026, 1, 1), null)
    };

    List<Commission__c> result = calculateOne(
      assignments,
      new List<Commission_Rule__c>{ rule(olderPlan, 0, null, 5), newerRule },
      1000
    );

    Assert.areEqual(
      newerRule.Id,
      result[0].Commission_Rule__c,
      'Assignment with latest start must win'
    );
    Assert.areEqual(80.00, result[0].Amount__c, 'Amount__c');
  }

  @IsTest
  static void calculate_nullAmount_noCommission() {
    Assert.isTrue(
      calculateOne(currentAssignments(), twoBands(), null).isEmpty(),
      'Null amount must not generate a commission'
    );
  }

  @IsTest
  static void calculate_zeroAmount_noCommission() {
    Assert.isTrue(
      calculateOne(currentAssignments(), twoBands(), 0).isEmpty(),
      'Zero amount must not generate a commission'
    );
  }

  @IsTest
  static void calculate_rounding_halfUp() {
    // 333.33 x 7.5% = 24.99975
    List<Commission__c> result = calculateOne(
      currentAssignments(),
      new List<Commission_Rule__c>{ rule(PLAN, 0, null, 7.5) },
      333.33
    );

    Assert.areEqual(
      25.00,
      result[0].Amount__c,
      'Amount__c must be rounded HALF_UP to 2 decimals'
    );
  }

  private static List<Commission__c> calculateOne(
    List<Plan_Assignment__c> assignments,
    List<Commission_Rule__c> rules,
    Decimal amount
  ) {
    return new CommissionCalculator(assignments, rules)
      .calculate(new List<Opportunity>{ opp(amount) });
  }

  private static List<Plan_Assignment__c> currentAssignments() {
    return new List<Plan_Assignment__c>{
      assignment(
        PLAN,
        Date.newInstance(2026, 1, 1),
        Date.newInstance(2026, 12, 31)
      )
    };
  }

  private static List<Commission_Rule__c> twoBands() {
    return new List<Commission_Rule__c>{
      rule(PLAN, 0, 1000, 5),
      rule(PLAN, 1000, null, 10)
    };
  }

  private static Plan_Assignment__c assignment(
    Id planId,
    Date startDate,
    Date endDate
  ) {
    return new Plan_Assignment__c(
      Id = fflib_IDGenerator.generate(Plan_Assignment__c.SObjectType),
      Seller__c = SELLER,
      Commission_Plan__c = planId,
      Start_Date__c = startDate,
      End_Date__c = endDate
    );
  }

  private static Commission_Rule__c rule(
    Id planId,
    Decimal minAmount,
    Decimal maxAmount,
    Decimal rate
  ) {
    return new Commission_Rule__c(
      Id = fflib_IDGenerator.generate(Commission_Rule__c.SObjectType),
      Commission_Plan__c = planId,
      Min_Amount__c = minAmount,
      Max_Amount__c = maxAmount,
      Rate__c = rate
    );
  }

  private static Opportunity opp(Decimal amount) {
    return new Opportunity(
      Id = fflib_IDGenerator.generate(Opportunity.SObjectType),
      OwnerId = SELLER,
      CloseDate = CLOSE_DATE,
      Amount = amount
    );
  }
}

public with sharing class test {
    public test() {

    }
    @IsTest
static void testProcessLeadScore() {
    // 🔧 Set required settings
    Sf.settings.setString('AzureFaradayApp', 'fardayapi-qa');
    Sf.settings.setString('AzureFunctionKeys-fardayapi-qa', '{"leadscore":"key123"}');
    Sf.settings.setString('GMAP-Key', 'testGMAPKey');

    // 🧪 Create test lead
    Lead testLead = (Lead) TestDataFactory.createSObject(
        'Lead',
        new Map<String, Object>{
            'FirstName' => 'Test',
            'LastName' => 'User',
            'Phone' => '5551234567',
            'Street' => '789 Elm St',
            'City' => 'Houston',
            'State' => 'TX',
            'PostalCode' => '77002',
            'Company' => 'Test Company',
            'LeadSource' => 'Affiliate'
        },
        true
    );

    // 📦 Prepare lead score input
    AzureDto.LeadScore leadScore = new AzureDto.LeadScore();
    leadScore.LeadId = testLead.Id;
    leadScore.Email = 'test@example.com';
    leadScore.FirstName = testLead.FirstName;
    leadScore.LastName = testLead.LastName;
    leadScore.Phone = testLead.Phone;
    leadScore.Street = testLead.Street;
    leadScore.City = testLead.City;
    leadScore.State = testLead.State;
    leadScore.PostalCode = testLead.PostalCode;

    // 🔁 Mock API response with correct nested structure
    new HttpMock(200, 
        '{ "leadScoreResponse": { ' +
            '"fdy_outcome_df658cc0_159d_469d_b179_486c3090af82_propensity_probability": 0.95,' +
            '"fdy_outcome_df658cc0_159d_469d_b179_486c3090af82_propensity_percentile": 88' +
        '}}'
    );

    // 🚀 Execute
    Test.startTest();
    Map<String, Object> response = AzureService.OBJ.processLeadScore(leadScore);
    Test.stopTest();

    // ✅ Assert
    System.assertEquals(0.95, response.get('propensity_probability'));
    System.assertEquals(88, response.get('propensity_percentile'));
}
}
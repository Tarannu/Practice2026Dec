trigger OpportunityTrigger on Opportunity(after update) {
    for (Opportunity opp : Trigger.new) {
        if (opp.StageName == 'Closed Won') {
            Account acc = [SELECT Id, Description FROM Account WHERE Id = :opp.AccountId];
            acc.Description = 'Customer since ' + Date.today();
            update acc;

            Task welcome = new Task(
                Subject = 'Send the welcome pack',
                WhatId = opp.Id,
                OwnerId = '0055g00000Abc12'
            );
            insert welcome;
        }
    }
}
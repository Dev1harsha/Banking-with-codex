public with sharing class Bank360Controller {
    @AuraEnabled
    public static List<Customer_Onboarding__c> recent() {
        try {
            return Bank360Onboarding.recent();
        } catch (Bank360Onboarding.OnboardingException error) {
            throw new AuraHandledException(error.getMessage());
        }
    }

    @AuraEnabled
    public static String verify(String externalId) {
        try {
            return Bank360Verification.verify(externalId).decision;
        } catch (Bank360Onboarding.OnboardingException error) {
            throw new AuraHandledException(error.getMessage());
        }
    }
}

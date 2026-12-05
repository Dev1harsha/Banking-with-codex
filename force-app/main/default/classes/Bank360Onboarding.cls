public with sharing class Bank360Onboarding {
    public class OnboardingException extends Exception {
        public Integer status;
        public String code;
    }

    public class Intake {
        public String externalId;
        public String entityType;
        public String displayName;
    }

    public static OnboardingException fail(Integer status, String code, String message) {
        OnboardingException error = new OnboardingException(message);
        error.status = status;
        error.code = code;
        return error;
    }

    public static String key(String value) {
        if (String.isBlank(value) || !Pattern.matches('[a-zA-Z0-9_-]{1,40}', value.trim())) {
            throw fail(400, 'INVALID_ID', 'Use 1–40 letters, digits, underscores, or hyphens.');
        }
        return value.trim().toUpperCase();
    }

    private static Set<String> personas() {
        Set<String> result = new Set<String>();
        if (FeatureManagement.checkPermission('Bank360_Business')) result.add('Business');
        if (FeatureManagement.checkPermission('Bank360_Individual')) result.add('Individual');
        if (result.isEmpty()) throw fail(403, 'FORBIDDEN', 'An onboarding persona is required.');
        return result;
    }

    public static Intake create(Intake input) {
        Set<String> allowed = personas();
        if (input == null || String.isBlank(input.displayName) || input.displayName.trim().length() > 120
                || (input.entityType != 'Business' && input.entityType != 'Individual')) {
            throw fail(400, 'INVALID_INTAKE', 'Supply a valid entity type and a name of 1–120 characters.');
        }
        if (!allowed.contains(input.entityType)) {
            throw fail(403, 'FORBIDDEN', 'The assigned persona does not allow this entity type.');
        }
        Customer_Onboarding__c record = new Customer_Onboarding__c(
            External_Id__c = key(input.externalId), Entity_Type__c = input.entityType,
            Display_Name__c = input.displayName.trim()
        );
        Database.SaveResult result = Database.insert(record, false, AccessLevel.USER_MODE);
        if (!result.isSuccess()) {
            if (result.getErrors()[0].getStatusCode() == StatusCode.DUPLICATE_VALUE) {
                throw fail(409, 'DUPLICATE_ID', 'The reference is already registered.');
            }
            throw fail(500, 'SAVE_FAILED', 'The intake could not be saved.');
        }
        return dto(record);
    }

    public static Intake getByKey(String value) {
        Set<String> allowed = personas();
        String reference = key(value);
        List<Customer_Onboarding__c> rows = [
            SELECT External_Id__c, Entity_Type__c, Display_Name__c FROM Customer_Onboarding__c
            WHERE External_Id__c = :reference AND Entity_Type__c IN :allowed WITH USER_MODE LIMIT 1
        ];
        if (rows.isEmpty()) throw fail(404, 'NOT_FOUND', 'The onboarding record was not found.');
        return dto(rows[0]);
    }

    public static List<Customer_Onboarding__c> recent() {
        Set<String> allowed = personas();
        return [SELECT Id, External_Id__c, Entity_Type__c, Display_Name__c FROM Customer_Onboarding__c
            WHERE Entity_Type__c IN :allowed WITH USER_MODE ORDER BY CreatedDate DESC, Id DESC LIMIT 25];
    }

    private static Intake dto(Customer_Onboarding__c record) {
        Intake output = new Intake();
        output.externalId = record.External_Id__c;
        output.entityType = record.Entity_Type__c;
        output.displayName = record.Display_Name__c;
        return output;
    }
}

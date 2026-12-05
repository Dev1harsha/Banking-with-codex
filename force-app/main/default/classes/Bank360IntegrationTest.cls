@IsTest
private class Bank360IntegrationTest {
    @TestSetup
    static void setup() {
        for (String persona : new List<String>{ 'Business', 'Individual', 'NoPersona' }) {
            User actor = new User(Alias = persona.left(5), LastName = 'Bank360Test' + persona,
                Email = 'bank360@example.invalid',
                Username = persona + '.' + UserInfo.getOrganizationId() + '.' +
                    String.valueOf(Crypto.getRandomLong()) + '@example.invalid',
                ProfileId = UserInfo.getProfileId(), TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
            insert actor;
            if (persona == 'NoPersona') continue;
            PermissionSet grant = [SELECT Id FROM PermissionSet WHERE Name = :('Bank360_' + persona) LIMIT 1];
            insert new PermissionSetAssignment(AssigneeId = actor.Id, PermissionSetId = grant.Id);
        }
    }

    private static User actor(String persona) {
        return [SELECT Id FROM User WHERE LastName = :('Bank360Test' + persona) LIMIT 1];
    }

    private static Map<String, Object> request(String method, String suffix, String body, Integer status) {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/bank360/v1/onboardings/' + suffix;
        req.httpMethod = method;
        if (body != null) req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        if (method == 'GET') Bank360Rest.read();
        else Bank360Rest.write();
        System.assertEquals(status, RestContext.response.statusCode, RestContext.response.responseBody.toString());
        return (Map<String, Object>) JSON.deserializeUntyped(RestContext.response.responseBody.toString());
    }

    private static String intake(String key, String persona) {
        return JSON.serialize(new Map<String, String>{
            'externalId' => key, 'entityType' => persona, 'displayName' => 'Synthetic Demo'
        });
    }

    @IsTest
    static void inboundContractAndPersonaIsolation() {
        System.runAs(actor('Business')) {
            System.assertEquals('BIZ-1', request('POST', '', intake('biz-1', 'Business'), 201).get('externalId'));
            System.assertEquals('Synthetic Demo', request('GET', 'BIZ-1', null, 200).get('displayName'));
            System.assertEquals('DUPLICATE_ID', request('POST', '', intake('BIZ-1', 'Business'), 409).get('code'));
            request('POST', '', '{broken', 400);
            request('POST', '', intake('IND-1', 'Individual'), 403);
            request('POST', 'BIZ-1/verification', '{}', 400);
            System.assertEquals(1, Bank360Controller.recent().size());
        }
        System.runAs(actor('Individual')) {
            request('GET', 'BIZ-1', null, 404);
            request('POST', 'BIZ-1/verification', null, 404);
            request('POST', '', intake('IND-1', 'Individual'), 201);
            System.assertEquals('Individual', request('GET', 'IND-1', null, 200).get('entityType'));
        }
    }

    @IsTest
    static void rejectsUnauthorizedControllerAndDirectWrites() {
        System.runAs(actor('NoPersona')) {
            Boolean rejected = false;
            try {
                Bank360Controller.recent();
            } catch (AuraHandledException error) {
                rejected = true;
            }
            System.assert(rejected, 'The controller must reject users with no persona.');
        }
        System.runAs(actor('Individual')) {
            Boolean rejected = false;
            try {
                Bank360Controller.verify('MISSING');
            } catch (AuraHandledException error) {
                rejected = true;
            }
            System.assert(rejected, 'Verification requires a record accessible to this persona.');
            Database.SaveResult result = Database.insert(new Customer_Onboarding__c(
                External_Id__c = 'BIZ-DIRECT', Entity_Type__c = 'Business', Display_Name__c = 'Wrong persona'
            ), false, AccessLevel.USER_MODE);
            System.assert(!result.isSuccess(), 'Direct object inserts must enforce the persona.');
            System.assertEquals(StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION, result.getErrors()[0].getStatusCode());
        }
    }

    private class ProviderMock implements HttpCalloutMock {
        private Integer status;
        private String body;

        ProviderMock(Integer status, String body) {
            this.status = status;
            this.body = body;
        }

        public HttpResponse respond(HttpRequest req) {
            System.assertEquals('callout:Bank360_Verification/verify', req.getEndpoint());
            System.assertEquals('POST', req.getMethod());
            Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(req.getBody());
            System.assertEquals(2, payload.size());
            System.assertEquals('BIZ-REVIEW', payload.get('externalId'));
            System.assertEquals('Business', payload.get('entityType'));
            HttpResponse response = new HttpResponse();
            response.setStatusCode(status);
            response.setBody(body);
            return response;
        }
    }

    @IsTest
    static void outboundContract() {
        System.runAs(actor('Business')) {
            request('POST', '', intake('BIZ-REVIEW', 'Business'), 201);
            Test.startTest();
            Test.setMock(HttpCalloutMock.class,
                new ProviderMock(200, '{"externalId":"BIZ-REVIEW","decision":"Review"}'));
            System.assertEquals('Review', request('POST', 'BIZ-REVIEW/verification', null, 200).get('decision'));
            System.assertEquals('Review', Bank360Controller.verify('BIZ-REVIEW'));
            Test.setMock(HttpCalloutMock.class, new ProviderMock(502, '{}'));
            System.assertEquals('PROVIDER_UNAVAILABLE',
                request('POST', 'BIZ-REVIEW/verification', null, 503).get('code'));
            Test.setMock(HttpCalloutMock.class, new ProviderMock(200, '{broken'));
            request('POST', 'BIZ-REVIEW/verification', null, 503);
            Test.stopTest();
        }
    }
}

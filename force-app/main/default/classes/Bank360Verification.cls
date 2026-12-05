public with sharing class Bank360Verification {
    public class Result {
        public String externalId;
        public String decision;
    }

    public static Result verify(String externalId) {
        Bank360Onboarding.Intake intake = Bank360Onboarding.getByKey(externalId);
        HttpRequest request = new HttpRequest();
        request.setEndpoint('callout:Bank360_Verification/verify');
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setHeader('Accept', 'application/json');
        request.setTimeout(5000);
        request.setBody(JSON.serialize(new Map<String, String>{
            'externalId' => intake.externalId, 'entityType' => intake.entityType
        }));
        try {
            HttpResponse response = new Http().send(request);
            if (response.getStatusCode() == 200) {
                Result result = (Result) JSON.deserialize(response.getBody(), Result.class);
                if (result != null && intake.externalId.equals(result.externalId)
                        && (result.decision == 'Clear' || result.decision == 'Review')) {
                    return result;
                }
            }
        } catch (CalloutException error) {
            throw unavailable();
        } catch (JSONException error) {
            throw unavailable();
        }
        throw unavailable();
    }

    private static Bank360Onboarding.OnboardingException unavailable() {
        return Bank360Onboarding.fail(503, 'PROVIDER_UNAVAILABLE', 'Verification is temporarily unavailable.');
    }
}

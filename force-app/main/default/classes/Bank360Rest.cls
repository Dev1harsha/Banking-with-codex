@RestResource(urlMapping='/bank360/v1/onboardings/*')
global with sharing class Bank360Rest {
    private static final String BASE = '/bank360/v1/onboardings';

    @HttpGet
    global static void read() {
        dispatch(false);
    }

    @HttpPost
    global static void write() {
        dispatch(true);
    }

    private static void dispatch(Boolean isPost) {
        RestRequest request = RestContext.request;
        String path = request.requestURI.substringAfter(BASE);
        try {
            if (isPost && (path == '' || path == '/')) {
                if (request.requestBody == null || request.requestBody.size() > 4096) {
                    throw Bank360Onboarding.fail(400, 'INVALID_BODY', 'Supply a JSON intake body of up to 4 KB.');
                }
                Bank360Onboarding.Intake intake = (Bank360Onboarding.Intake) JSON.deserializeStrict(
                    request.requestBody.toString(), Bank360Onboarding.Intake.class
                );
                respond(201, Bank360Onboarding.create(intake));
            } else if (!isPost && Pattern.matches('/[^/]+', path)) {
                respond(200, Bank360Onboarding.getByKey(path.substring(1)));
            } else if (isPost && Pattern.matches('/[^/]+/verification', path)) {
                if (request.requestBody != null && request.requestBody.size() > 0) {
                    throw Bank360Onboarding.fail(400, 'UNEXPECTED_BODY', 'Verification does not accept a request body.');
                }
                respond(200, Bank360Verification.verify(path.split('/')[1]));
            } else {
                respondError(404, 'NOT_FOUND', 'No operation matches this path.');
            }
        } catch (JSONException error) {
            respondError(400, 'INVALID_JSON', 'Supply a valid JSON intake body.');
        } catch (Bank360Onboarding.OnboardingException error) {
            respondError(error.status, error.code, error.getMessage());
        } catch (Exception error) {
            respondError(500, 'INTERNAL_ERROR', 'The request could not be completed.');
        }
    }

    private static void respondError(Integer status, String code, String message) {
        respond(status, new Map<String, String>{ 'code' => code, 'message' => message });
    }

    private static void respond(Integer status, Object payload) {
        RestContext.response.statusCode = status;
        RestContext.response.addHeader('Content-Type', 'application/json; charset=UTF-8');
        RestContext.response.addHeader('Cache-Control', 'no-store');
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(payload));
    }
}

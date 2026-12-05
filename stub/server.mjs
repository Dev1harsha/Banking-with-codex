import { timingSafeEqual } from 'node:crypto';
import { createServer } from 'node:http';

const apiKey = process.env.BANK360_STUB_KEY;
if (!apiKey || apiKey.length < 32) {
    throw new Error('Set BANK360_STUB_KEY to a random secret of at least 32 characters.');
}

const expectedKey = Buffer.from(apiKey);

function send(response, status, body) {
    response.writeHead(status, {
        'Content-Type': 'application/json',
        'Cache-Control': 'no-store'
    });
    response.end(JSON.stringify(body));
}

const server = createServer(async (request, response) => {
    if (request.method !== 'POST' || request.url !== '/verify') {
        request.resume();
        return send(response, 404, { code: 'NOT_FOUND' });
    }
    const receivedKey = Buffer.from(request.headers['x-bank360-key'] || '');
    if (receivedKey.length !== expectedKey.length || !timingSafeEqual(receivedKey, expectedKey)) {
        request.resume();
        return send(response, 401, { code: 'UNAUTHORIZED' });
    }

    let size = 0;
    const chunks = [];
    try {
        for await (const chunk of request.iterator({ destroyOnReturn: false })) {
            size += chunk.length;
            if (size > 4096) {
                request.resume();
                return send(response, 413, { code: 'BODY_TOO_LARGE' });
            }
            chunks.push(chunk);
        }
        const payload = JSON.parse(Buffer.concat(chunks).toString('utf8'));
        if (typeof payload?.externalId !== 'string' ||
            !/^[A-Z0-9_-]{1,40}$/.test(payload.externalId) ||
            !['Business', 'Individual'].includes(payload.entityType)) {
            return send(response, 400, { code: 'INVALID_INPUT' });
        }
        if (payload.externalId.endsWith('-UNAVAILABLE')) {
            return send(response, 503, { code: 'DEMO_UNAVAILABLE' });
        }
        return send(response, 200, {
            externalId: payload.externalId,
            decision: payload.externalId.endsWith('-REVIEW') ? 'Review' : 'Clear'
        });
    } catch {
        if (!response.destroyed) send(response, 400, { code: 'INVALID_JSON' });
    }
});

server.listen(process.env.PORT || 8080);

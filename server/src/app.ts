import fastifyStatic from '@fastify/static';
import type { HealthResponse } from '@starhub/shared';
import Fastify, { type FastifyInstance, type FastifyServerOptions } from 'fastify';
import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

/** Interface compilada, resolvida a partir deste pacote (vale para src/ e dist/). */
const defaultWebDir = fileURLToPath(new URL('../../web/dist', import.meta.url));

export interface AppOptions {
  logger?: FastifyServerOptions['logger'];
  webDir?: string;
}

export async function buildApp(options: AppOptions = {}): Promise<FastifyInstance> {
  const app = Fastify({ logger: options.logger ?? false });
  const webDir = options.webDir ?? defaultWebDir;
  const hasWeb = existsSync(webDir);

  app.get('/api/health', (): HealthResponse => ({ ok: true }));

  if (hasWeb) await app.register(fastifyStatic, { root: webDir });

  // Rotas da interface (/login, /p/:slug) devolvem o index.html; a API responde 404 em JSON.
  app.setNotFoundHandler((request, reply) => {
    const isPage = request.method === 'GET' && !/^\/(api|ws)(\/|\?|$)/.test(request.url);
    if (hasWeb && isPage) return reply.sendFile('index.html');
    return reply.code(404).send({ error: { code: 'not_found', message: 'Não encontrado.' } });
  });

  return app;
}

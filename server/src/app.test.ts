import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { buildApp } from './app.js';

describe('buildApp', () => {
  let webDir: string;

  beforeAll(async () => {
    webDir = await mkdtemp(path.join(tmpdir(), 'starhub-web-'));
    await writeFile(path.join(webDir, 'index.html'), '<title>StarHub</title>');
  });

  afterAll(async () => {
    await rm(webDir, { recursive: true, force: true });
  });

  it('responde o health', async () => {
    const app = await buildApp({ webDir });
    const response = await app.inject('/api/health');
    expect(response.json()).toEqual({ ok: true });
    await app.close();
  });

  it('entrega a interface nas rotas dela e 404 em JSON na API', async () => {
    const app = await buildApp({ webDir });
    expect((await app.inject('/p/meu-projeto')).body).toContain('StarHub');
    for (const url of ['/api/nada', '/api?x=1', '/ws/terminal/1']) {
      const response = await app.inject(url);
      expect(response.statusCode, url).toBe(404);
      expect(response.json().error.code, url).toBe('not_found');
    }
    await app.close();
  });
});

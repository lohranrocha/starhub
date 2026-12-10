import { DEFAULT_PORT } from '@starhub/shared';
import { buildApp } from './app.js';

const app = await buildApp({ logger: true });

for (const signal of ['SIGINT', 'SIGTERM'] as const) {
  process.once(signal, () => void app.close().then(() => process.exit(0)));
}

// Só loopback: o acesso de outros aparelhos é pelo `tailscale serve`.
await app.listen({ host: '127.0.0.1', port: DEFAULT_PORT });

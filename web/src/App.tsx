import { useEffect, useState } from 'react';

type ServerState = 'conectando' | 'conectado' | 'sem resposta';

export function App() {
  const [state, setState] = useState<ServerState>('conectando');

  useEffect(() => {
    const controller = new AbortController();
    fetch('/api/health', { signal: controller.signal })
      .then((response) => setState(response.ok ? 'conectado' : 'sem resposta'))
      .catch(() => {
        if (!controller.signal.aborted) setState('sem resposta');
      });
    return () => controller.abort();
  }, []);

  return (
    <main>
      <h1>StarHub</h1>
      <p>Servidor: {state}</p>
    </main>
  );
}


      import('./seed-learning-zambia.ts')
        .then(m => process.stdout.write(JSON.stringify(m.ZAMBIA_MODULES ?? m.default?.ZAMBIA_MODULES ?? [])))
        .catch(e => { console.error(e.message); process.exit(1); });
    
/* Counts dashboard totals up from zero. The server-rendered value is always the final value. */
(() => {
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) { return; }
    document.querySelectorAll('.dashboard-overview .metric-value').forEach((element) => {
        const finalText = element.textContent;
        const total = Number(finalText);
        if (!Number.isInteger(total) || total < 1) { return; }
        const startedAt = performance.now();
        const step = (now) => {
            const progress = Math.min(1, Math.max(0, (now - startedAt) / 900));
            element.textContent = progress < 1 ? Math.round(total * (1 - (1 - progress) ** 3)) : finalText;
            if (progress < 1) { requestAnimationFrame(step); }
        };
        requestAnimationFrame(step);
    });
})();

/* Tilts dashboard cards towards the pointer and moves their glow with it. */
(() => {
    if (!matchMedia('(hover: hover) and (prefers-reduced-motion: no-preference)').matches) { return; }
    document.querySelectorAll('.dashboard-overview :is(.metric,.module)').forEach((card) => {
        card.addEventListener('pointermove', (event) => {
            const bounds = card.getBoundingClientRect();
            const x = Math.min(1, Math.max(0, (event.clientX - bounds.left) / bounds.width));
            const y = Math.min(1, Math.max(0, (event.clientY - bounds.top) / bounds.height));
            card.style.setProperty('--fx-x', `${x * 100}%`);
            card.style.setProperty('--fx-y', `${y * 100}%`);
            card.style.setProperty('--fx-tilt-x', `${(0.5 - y) * 9}deg`);
            card.style.setProperty('--fx-tilt-y', `${(x - 0.5) * 9}deg`);
        });
        card.addEventListener('pointerleave', () => {
            ['--fx-x', '--fx-y', '--fx-tilt-x', '--fx-tilt-y'].forEach((name) => card.style.removeProperty(name));
        });
    });
})();

(() => {
    const session = document.querySelector('meta[name="admin-session"]');
    if (!session) return;

    let renewAt = Date.now() + Math.max(0, Number(session.dataset.expiresIn) - 120) * 1000;
    let pending = null;
    let timer;
    let expired = false;

    function schedule(delay = Math.max(1000, renewAt - Date.now())) {
        clearTimeout(timer);
        timer = setTimeout(renew, delay);
    }

    function showSignIn() {
        expired = true;
        const notice = document.createElement('p');
        notice.className = 'flash error';
        notice.setAttribute('role', 'alert');
        notice.append('Your session has expired. ');
        const link = document.createElement('a');
        link.href = session.dataset.loginUrl;
        link.target = '_blank';
        link.rel = 'noopener';
        link.textContent = 'Sign in again in a new tab';
        notice.append(link, ' to continue. Your work on this page has been kept.');
        document.querySelector('main').prepend(notice);
    }

    async function requestRenewal() {
        const response = await fetch(session.dataset.refreshUrl, {
            method: 'POST',
            credentials: 'same-origin',
            headers: { Accept: 'application/json', 'X-CSRF-TOKEN': session.dataset.csrfToken },
        });
        if (response.status === 401 || response.status === 419) {
            showSignIn();
            return;
        }
        if (!response.ok) throw new Error('Session renewal unavailable.');
        const result = await response.json();
        if (!Number.isFinite(result.expires_in) || result.expires_in <= 0) {
            throw new Error('Session expiry unavailable.');
        }
        renewAt = Date.now() + Math.max(0, result.expires_in - 120) * 1000;
        schedule();
    }

    function renew() {
        if (expired || pending || document.visibilityState === 'hidden') return;
        // Serialize tabs so rotating a shared refresh cookie cannot look like a replay.
        pending = (navigator.locks
            ? navigator.locks.request('setu-admin-session-refresh', requestRenewal)
            : requestRenewal())
            .catch(() => schedule(30000))
            .finally(() => { pending = null; });
    }

    document.addEventListener('visibilitychange', () => {
        if (document.visibilityState === 'visible' && Date.now() >= renewAt) renew();
    });
    window.addEventListener('online', () => {
        if (Date.now() >= renewAt) renew();
    });
    schedule();
})();

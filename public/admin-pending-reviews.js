const pendingReviewMenu = document.querySelector('[data-pending-reviews]');
if (pendingReviewMenu) {
    document.addEventListener('click', (event) => {
        if (!pendingReviewMenu.contains(event.target)) pendingReviewMenu.open = false;
    });
    pendingReviewMenu.addEventListener('keydown', (event) => {
        if (event.key === 'Escape') {
            pendingReviewMenu.open = false;
            pendingReviewMenu.querySelector('summary').focus();
        }
    });
}

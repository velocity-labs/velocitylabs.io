// "Send us a message" (blocks/cta-band.html) opens the contact form in a
// dialog instead of leaving for the home page's form. Without JavaScript the
// link still goes there.
export function init() {
  const dialog = document.querySelector('[data-contact-dialog]');
  if (!dialog) return;

  document.querySelectorAll('[data-contact-open]').forEach((link) => {
    link.addEventListener('click', (e) => {
      e.preventDefault();
      dialog.showModal();
      dialog.querySelector('input:not([type="hidden"]), textarea')?.focus();
    });
  });
  dialog.querySelector('[data-contact-close]').addEventListener('click', () => dialog.close());
  // a click on the backdrop (outside the dialog's box) closes it
  dialog.addEventListener('click', (e) => {
    if (e.target !== dialog) return;
    const box = dialog.getBoundingClientRect();
    const inside = e.clientX >= box.left && e.clientX <= box.right && e.clientY >= box.top && e.clientY <= box.bottom;
    if (!inside) dialog.close();
  });
}

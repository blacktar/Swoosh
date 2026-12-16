const desk = document.querySelector('.desk');
const statusText = document.querySelector('[role=status]');
let east = false, hide, preview;
function move(right) {
  clearTimeout(preview);
  clearTimeout(hide);
  const blocked = right === east;
  const side = right ? 'right' : 'left';
  east = right;
  desk.classList.toggle('east', east);
  desk.classList.toggle('blocked', blocked);
  desk.querySelectorAll('i').forEach(icon => icon.textContent = right ? '→' : '←');
  desk.classList.add('show');
  statusText.textContent = blocked ? 'No display further ' + side : 'Window on ' + side + ' display';
  hide = setTimeout(() => desk.classList.remove('show'), 650);
}
document.querySelector('#left').onclick = () => move(false);
document.querySelector('#right').onclick = () => move(true);
document.addEventListener('keydown', event => {
  if (event.altKey || event.metaKey || event.ctrlKey || event.shiftKey) return;
  if (['ArrowLeft','ArrowRight'].includes(event.key)) {
    event.preventDefault();
    move(event.key === 'ArrowRight');
  }
});
if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
  const observer = new IntersectionObserver(entries => {
    if (entries[0].intersectionRatio < .55) return;
    observer.disconnect();
    preview = setTimeout(() => {
      move(true);
      preview = setTimeout(() => move(false), 2000);
    }, 1050);
  }, {threshold:.55});
  observer.observe(desk);
}

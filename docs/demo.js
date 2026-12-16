const desk = document.querySelector('.desk');
const statusText = document.querySelector('[role=status]');
const sample = desk.querySelector('.window');
const toggle = document.querySelector('#layout');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
let grid = false, x = 0, y = 0, hide, preview, observer;
const moves = {
  left: [-1,0,'←'], right: [1,0,'→'], up: [0,-1,'↑'], down: [0,1,'↓']
};
function stopPreview() {
  observer?.disconnect();
  clearTimeout(preview);
}
function position() {
  desk.classList.toggle('east', !grid && x === 1);
  sample.style.setProperty('--x', x * 34 + 'cqw');
  sample.style.setProperty('--y', y * 20 + 'cqw');
  desk.querySelectorAll('.mac').forEach((mac,i) => mac.classList.toggle('active', grid && i === y*3+x));
}
function move(direction) {
  stopPreview();
  clearTimeout(hide);
  const [dx,dy,arrow] = moves[direction];
  const blocked = x+dx < 0 || y+dy < 0 || x+dx >= (grid ? 3 : 2) || y+dy >= (grid ? 3 : 1);
  if (!blocked) { x += dx; y += dy; }
  position();
  desk.classList.toggle('blocked',blocked);
  desk.querySelectorAll('i').forEach(icon => icon.textContent = arrow);
  desk.classList.add('show');
  statusText.textContent = blocked ? 'No display in that direction' :
    grid ? 'Window in row ' + (y+1) + ', column ' + (x+1) : 'Window on ' + direction + ' display';
  hide = setTimeout(() => desk.classList.remove('show'),650);
}
toggle.onclick = () => {
  stopPreview();
  clearTimeout(hide);
  desk.classList.remove('show','blocked');
  grid = !grid;
  sample.style.transition = 'none';
  desk.classList.toggle('grid',grid);
  const original = desk.querySelector('.mac');
  if (grid) {
    for (let i=0;i<7;i++) desk.insertBefore(original.cloneNode(true),sample);
  } else {
    desk.querySelectorAll('.mac').forEach((mac,i) => { if (i>=2) mac.remove(); });
  }
  x = y = grid ? 1 : 0;
  position();
  void sample.offsetWidth;
  sample.style.transition = '';
  for (const id of ['up','down']) document.getElementById(id).hidden = !grid;
  toggle.textContent = grid ? 'Back to 2' : 'Try 3 × 3';
  toggle.setAttribute('aria-pressed',String(grid));
  statusText.textContent = grid ? 'Nine displays. Window on the centre display.' : 'Two displays. Window on the left.';
};
for (const direction of Object.keys(moves)) document.getElementById(direction).onclick = () => move(direction);
document.addEventListener('keydown', event => {
  if (event.altKey || event.metaKey || event.ctrlKey || event.shiftKey) return;
  const direction = event.key.replace(/^Arrow/,'').toLowerCase();
  if (!event.key.startsWith('Arrow') || !Object.hasOwn(moves,direction)) return;
  if (!grid && moves[direction][1]) return;
  const rect = desk.getBoundingClientRect();
  if (rect.bottom < 0 || rect.top > innerHeight) return;
  event.preventDefault();
  move(direction);
});
if (!reduced.matches) {
  observer = new IntersectionObserver(entries => {
    if (entries[0].intersectionRatio < .55) return;
    observer.disconnect();
    preview = setTimeout(() => {
      move('right');
      preview = setTimeout(() => move('left'),2000);
    },1050);
  },{threshold:.55});
  observer.observe(desk);
}

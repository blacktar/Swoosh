const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const html = fs.readFileSync(process.argv[2] || 'docs/index.html', 'utf8');
assert.match(html, /class="download" href="https:\/\/github.com\/blacktar\/Swoosh\/releases\/latest\/"/);
const handlers = [];
const document = {
  querySelector(selector) {
    assert.equal(selector, 'a.download');
    return {addEventListener(type, handler) {
      assert.equal(type, 'click');
      handlers.push(handler);
    }};
  },
  createElement: () => ({setAttribute(){}}),
  getElementsByTagName: () => [{parentNode:{insertBefore(){}}}]
};
const ctx = {document};
ctx.window = ctx;
for (const [,script] of html.matchAll(/<script>([\s\S]*?)<\/script>/g)) {
  vm.runInNewContext(script,ctx);
}
assert.equal(handlers.length,1);
assert.equal(ctx.ga.q.length,2);
assert.equal(ctx.ga.q[1][1],'pageview');
handlers[0]();
assert.equal(ctx.ga.q.length,3);
assert.deepEqual(Array.from(ctx.ga.q[2]).slice(0,5),['send','event','Swöösh','download_click','Download for Mac']);
assert.equal(ctx.ga.q[2][5].transport,'beacon');
ctx.ga = undefined;
assert.doesNotThrow(() => handlers[0]());
console.log('Download click queues one event, preserves GitHub link and tolerates missing Analytics.');

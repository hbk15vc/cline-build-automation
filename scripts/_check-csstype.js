const fs = require('fs');
const lines = fs.readFileSync('c:/Users/hobum.kwon/Downloads/cline-build-automation/cline/webview-ui/node_modules/csstype/index.d.ts', 'utf8').split('\n');
const line = lines[4045];
console.log('len:', line.length);
console.log('col315-325:', JSON.stringify(line.substring(314, 325)));
// Search for */ in the line
const idx = line.indexOf('*/');
console.log('*/ at:', idx);
// Also check for /*
const idx2 = line.indexOf('/*');
console.log('/* at:', idx2);

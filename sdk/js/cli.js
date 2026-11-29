#!/usr/bin/env node
'use strict';

const { parseArgs } = require('node:util');
const { load } = require('./toolfile.js');

const USAGE = `usage: toolfile get [KEY] [--dir DIR]

Prints the value of KEY, a dotted path such as dialogue.decisions, as JSON.
Without KEY, prints every setting. DIR defaults to the working directory.
Exit status: 0 when the key is set, 1 when it is unset, 2 on an error.`;

function main(argv) {
  let parsed;
  try {
    parsed = parseArgs({ args: argv, allowPositionals: true, options: { dir: { type: 'string' }, help: { type: 'boolean', short: 'h' } } });
  } catch (error) {
    console.error(`${error.message}\n\n${USAGE}`);
    return 2;
  }
  const { values, positionals } = parsed;
  if (values.help) {
    console.log(USAGE);
    return 0;
  }
  if (positionals[0] !== 'get' || positionals.length > 2) {
    console.error(USAGE);
    return 2;
  }
  let found;
  try {
    found = load(values.dir);
  } catch (error) {
    console.error(`toolfile: ${error.message}`);
    return 2;
  }
  for (const part of positionals[1] ? positionals[1].split('.') : []) {
    if (typeof found !== 'object' || found === null || Array.isArray(found) || !Object.hasOwn(found, part)) return 1;
    found = found[part];
  }
  console.log(JSON.stringify(found));
  return 0;
}

process.exitCode = main(process.argv.slice(2));

export interface TestResult { name: string; ok: boolean; ms?: number; details: { line?: number; text: string }[] }
/** Reads the results of pinmira_test.h, AUnit and Unity from serial output. */
export class TestParser {
  results: TestResult[] = [];
  finished = false;
  private details: TestResult['details'] = [];
  line(s: string) {
    let m: RegExpExecArray | null;
    if ((m = /^@F (\d+) (.*)$/.exec(s))) this.details.push({ line: Number(m[1]), text: m[2] });
    else if ((m = /^@([PN]) (\S+) (\d+)$/.exec(s))) this.push(m[2], m[1] === 'P', Number(m[3]) / 1000);
    else if (/^@E \d+ \d+$/.test(s)) this.finished = true;
    else if ((m = /^Assertion failed: (.*), file .*, line (\d+)\.$/.exec(s))) this.details.push({ line: Number(m[2]), text: m[1] });
    else if ((m = /^Test (\S+) (passed|failed|skipped|timed out|expired)\.$/.exec(s))) this.push(m[1], m[2] === 'passed' || m[2] === 'skipped');
    else if (/^TestRunner summary:/.test(s)) this.finished = true;
    else if ((m = /^.*?:(\d+):(\w+):(PASS|FAIL|IGNORE)(?::\s*(.*))?$/.exec(s))) { if (m[3] === 'FAIL') this.details.push({ line: Number(m[1]), text: m[4] ?? '' }); this.push(m[2], m[3] !== 'FAIL'); }
    else if (/^\d+ Tests \d+ Failures \d+ Ignored/.test(s)) this.finished = true;
  }
  private push(name: string, ok: boolean, ms?: number) { this.results.push({ name, ok, ms, details: this.details }); this.details = []; }
}

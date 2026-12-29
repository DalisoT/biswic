/**
 * Generate a SQL file from the ZAMBIA_MODULES array in seed-learning-zambia.ts.
 * Uses Node to evaluate the TS file (with ts-node-via-esbuild or just import.meta).
 * Then writes a SQL file.
 */
const fs = require('fs');
const path = require('path');

const TS_PATH = path.join(__dirname, 'seed-learning-zambia.ts');
const JSON_PATH = path.join(__dirname, 'zambia-modules.json');
const SQL_PATH = path.join(__dirname, 'migrations', '20261012130000_zambia_literacy_seed.sql');

function esc(s) {
  if (s === null || s === undefined) return 'NULL';
  return "'" + String(s).replace(/'/g, "''") + "'";
}

async function main() {
  // Use dynamic import to load the TS file
  // First try tsx, fall back to esbuild-register
  let modules;
  try {
    // Use tsx if available
    const { execSync } = require('child_process');
    // Write a tiny JS shim that imports the TS via tsx
    const shim = `
      import('./seed-learning-zambia.ts')
        .then(m => process.stdout.write(JSON.stringify(m.ZAMBIA_MODULES ?? m.default?.ZAMBIA_MODULES ?? [])))
        .catch(e => { console.error(e.message); process.exit(1); });
    `;
    const shimPath = path.join(__dirname, 'shim.mjs');
    fs.writeFileSync(shimPath, shim, 'utf-8');
    const out = execSync(`npx tsx "${shimPath}"`, { encoding: 'utf-8' });
    fs.unlinkSync(shimPath);
    modules = JSON.parse(out);
    console.log(`Loaded ${modules.length} modules via tsx`);
  } catch (e) {
    console.error('tsx import failed, falling back to manual extraction:', e.message);
    // Manual extraction — replace strings, template literals, comments, and JSON.parse
    const text = fs.readFileSync(TS_PATH, 'utf-8');
    const m = text.match(/const ZAMBIA_MODULES\s*=\s*\[/);
    if (!m) throw new Error('ZAMBIA_MODULES not found');
    const start = text.indexOf('[', m.index);
    let depth = 0;
    let i = start;
    while (i < text.length) {
      const c = text[i];
      if (c === '[') depth++;
      else if (c === ']') { depth--; if (depth === 0) { i++; break; } }
      else if (c === '`') {
        i++;
        while (i < text.length && text[i] !== '`') {
          if (text[i] === '\\') i += 2;
          else if (text[i] === '$' && text[i+1] === '{') {
            i += 2;
            let d = 1;
            while (i < text.length && d > 0) {
              if (text[i] === '{') d++;
              else if (text[i] === '}') d--;
              i++;
            }
          } else i++;
        }
      }
      else if (c === '"' || c === "'") {
        const q = c;
        i++;
        while (i < text.length && text[i] !== q) {
          if (text[i] === '\\') i += 2;
          else i++;
        }
      }
      i++;
    }
    let arrText = text.slice(start, i);

    // Step 0: Replace bare Role.X identifiers (not in template literals) with quoted strings.
    // Audience arrays like [Role.MEMBER, Role.CHAIRPERSON] need to become ["MEMBER", "CHAIRPERSON"].
    // Match Role.X only when not inside a string or backtick (we'll handle the string cases separately).
    arrText = arrText.replace(/Role\.([A-Z_]+)/g, '"$1"');

    // Step 1: Replace template literals with JSON-quoted placeholders that
    // include __ROLE__ markers for ${Role.X}
    arrText = arrText.replace(/`([\s\S]*?)`/g, (match, body) => {
      const converted = body.replace(/\$\{\s*Role\.([A-Z_]+)\s*\}/g, '__ROLE__$1__ENDROLE__');
      return '"' + converted.replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\n/g, '\\n') + '"';
    });

    // Step 2: Convert single-quoted strings to double-quoted JSON strings.
    // Track JSON string state to avoid misinterpreting apostrophes inside strings.
    let out = '';
    let j = 0;
    let inJsonString = false;
    while (j < arrText.length) {
      const c = arrText[j];
      if (inJsonString) {
        // Inside a JSON string - emit everything literally except handle
        // the closing quote and escapes.
        if (c === '\\' && j+1 < arrText.length) {
          out += arrText[j] + arrText[j+1];
          j += 2;
          continue;
        }
        if (c === '"') {
          // closing quote
          out += c;
          j++;
          inJsonString = false;
          continue;
        }
        out += c;
        j++;
        continue;
      }
      if (c === '"') {
        // opening a JSON string (was a backtick or single-quote before)
        out += c;
        j++;
        inJsonString = true;
        continue;
      }
      if (c === "'") {
        // start of single-quoted JS string -> emit as JSON string
        let str = '';
        j++;
        while (j < arrText.length && arrText[j] !== "'") {
          if (arrText[j] === '\\' && arrText[j+1] === "'") {
            str += "'";
            j += 2;
          } else if (arrText[j] === '\\' && arrText[j+1] === '\\') {
            str += '\\\\';
            j += 2;
          } else {
            str += arrText[j];
            j++;
          }
        }
        out += '"' + str.replace(/\\/g, '\\\\').replace(/"/g, '\\"') + '"';
        j++; // skip closing '
        inJsonString = true;
        continue;
      }
      if (c === '/' && arrText[j+1] === '/') {
        // line comment
        while (j < arrText.length && arrText[j] !== '\n') j++;
        continue;
      }
      if (c === '/' && arrText[j+1] === '*') {
        // block comment
        j += 2;
        while (j < arrText.length && !(arrText[j] === '*' && arrText[j+1] === '/')) j++;
        j += 2;
        continue;
      }
      out += c;
      j++;
    }
    arrText = out;

    // Add quotes around unquoted object keys (word: value)
    arrText = arrText.replace(/([{,]\s*)([a-zA-Z_]\w*)(\s*):/g, '$1"$2":');
    // Remove trailing commas
    arrText = arrText.replace(/,(\s*[}\]])/g, '$1');

    fs.writeFileSync(JSON_PATH, arrText, 'utf-8');
    modules = JSON.parse(arrText);
    console.log(`Loaded ${modules.length} modules via manual extraction`);
  }

  fs.writeFileSync(JSON_PATH, JSON.stringify(modules, null, 2), 'utf-8');
  console.log(`JSON: ${JSON_PATH} (${fs.statSync(JSON_PATH).size} bytes)`);

  // Generate SQL
  const sql = [];
  sql.push('-- Seed: 10 Zambia + civil-servant financial literacy modules');
  sql.push('-- Run in Supabase SQL Editor. Idempotent (uses ON CONFLICT).');
  sql.push('-- Generated from prisma/seed-learning-zambia.ts');
  sql.push('');
  sql.push('BEGIN;');
  sql.push('');
  sql.push("SET LOCAL statement_timeout = '5min';");
  sql.push('');

  for (const m of modules) {
    const audienceArray = 'ARRAY[' + m.audience.map(r => `'${r}'::"Role"`).join(', ') + ']::"Role"[]';
    sql.push(`-- Module: ${m.slug}`);
    sql.push('DO $$');
    sql.push('DECLARE');
    sql.push('  v_module_id UUID;');
    sql.push('  v_quiz_id UUID;');
    sql.push('  v_question_id UUID;');
    sql.push('BEGIN');
    sql.push('');
    sql.push(`  INSERT INTO "LearningModule" (id, slug, title, summary, content, audience, "isPublished", "order", "createdAt", "updatedAt")`);
    sql.push(`  VALUES (gen_random_uuid(), ${esc(m.slug)}, ${esc(m.title)}, ${esc(m.summary)}, ${esc('See lessons for content.')}, ${audienceArray}, true, ${m.order}, NOW(), NOW())`);
    sql.push('  ON CONFLICT (slug) DO UPDATE SET');
    sql.push('    title = EXCLUDED.title,');
    sql.push('    summary = EXCLUDED.summary,');
    sql.push('    audience = EXCLUDED.audience,');
    sql.push('    "isPublished" = EXCLUDED."isPublished",');
    sql.push('    "order" = EXCLUDED."order",');
    sql.push('    "updatedAt" = NOW()');
    sql.push('  RETURNING id INTO v_module_id;');
    sql.push('');

    sql.push('  DELETE FROM "LearningLesson" WHERE "moduleId" = v_module_id;');
    sql.push('');
    for (const lesson of m.lessons) {
      sql.push(`  INSERT INTO "LearningLesson" (id, "moduleId", "order", title, content, "estimatedMin")`);
      sql.push(`  VALUES (gen_random_uuid(), v_module_id, ${lesson.order}, ${esc(lesson.title)}, ${esc(lesson.content)}, ${lesson.estimatedMin});`);
      sql.push('');
    }

    sql.push('  DELETE FROM "Quiz" WHERE "moduleId" = v_module_id;');
    sql.push('');
    sql.push(`  INSERT INTO "Quiz" (id, "moduleId", title, "passingScore", "createdAt")`);
    sql.push(`  VALUES (gen_random_uuid(), v_module_id, ${esc(m.quiz.title)}, ${m.quiz.passingScore}, NOW())`);
    sql.push('  RETURNING id INTO v_quiz_id;');
    sql.push('');
    for (const q of m.quiz.questions) {
      const expl = q.explanation ? esc(q.explanation) : 'NULL';
      sql.push(`  INSERT INTO "QuizQuestion" (id, "quizId", "order", prompt, type, explanation, points)`);
      sql.push(`  VALUES (gen_random_uuid(), v_quiz_id, ${q.order}, ${esc(q.prompt)}, '${q.type}'::"QuizQuestionType", ${expl}, 1)`);
      sql.push('  RETURNING id INTO v_question_id;');
      sql.push('');
      for (const o of q.options) {
        sql.push(`  INSERT INTO "QuizOption" (id, "questionId", text, "isCorrect", "order")`);
        sql.push(`  VALUES (gen_random_uuid(), v_question_id, ${esc(o.text)}, ${o.isCorrect ? 'true' : 'false'}, ${o.order});`);
      }
      sql.push('');
    }

    sql.push('END $$;');
    sql.push('');
  }

  sql.push('COMMIT;');
  sql.push('');
  sql.push('-- Verify');
  sql.push('SELECT slug, title, "order" FROM "LearningModule" WHERE "isPublished" = true ORDER BY "order";');

  fs.mkdirSync(path.dirname(SQL_PATH), { recursive: true });
  fs.writeFileSync(SQL_PATH, sql.join('\n'), 'utf-8');
  console.log(`SQL: ${SQL_PATH} (${fs.statSync(SQL_PATH).size.toLocaleString()} bytes)`);
  console.log(`Modules: ${modules.length}`);
  console.log(`Total lessons: ${modules.reduce((s, m) => s + m.lessons.length, 0)}`);
  console.log(`Total questions: ${modules.reduce((s, m) => s + m.quiz.questions.length, 0)}`);
}

main().catch(e => { console.error(e); process.exit(1); });

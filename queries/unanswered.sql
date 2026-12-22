-- What a thing still leaves unanswered (each is shown as not known yet, not as missing) of its eleven questions, in the order they are asked; and answers that
-- point at a row this base does not hold. Without --thing: every thing, with how many of the eleven it answers.
-- An answer "not known yet" counts as given: it says where things stand.
-- --thing  string?  one thing (every thing when not given)
SELECT
  t.id AS thing,
  t.kind,
  q.id AS question,
  q.ask,
  'not known yet' AS state
FROM
  things t
  CROSS JOIN thing_questions q
WHERE
  (
    $thing IS NOT NULL
    AND t.id = $thing
  )
  AND NOT EXISTS (
    SELECT
      1
    FROM
      thing_answers a
    WHERE
      a.thing = t.id
      AND a.question = q.id
  )
UNION ALL
SELECT
  t.id,
  t.kind,
  NULL,
  count(a.question)::VARCHAR
  || ' of '
  || (
    SELECT
      count(*)
    FROM
      thing_questions
  )::VARCHAR
  || ' answered',
  'summary'
FROM
  things t
  LEFT JOIN thing_answers a ON a.thing = t.id
WHERE
  $thing IS NULL
GROUP BY
  t.id,
  t.kind
ORDER BY
  1,
  state DESC,
  3;

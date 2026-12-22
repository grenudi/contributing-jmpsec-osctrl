-- The abbreviations in use: a phrase (a thing's id, words in dashes) and what its words are shortened to in an
-- agent's name (ideal-knowledge-base: ikb). ikb name reads this; a thing's --abbr says one.
SELECT
  id AS phrase,
  abbr
FROM
  things
WHERE
  abbr IS NOT NULL
ORDER BY
  id;

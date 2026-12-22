-- A thing: one of the kinds of thing (tad q row --id KIND; the kinds are this base's `kinds`), named, with the level
-- it is asked at. Its answers to the eleven questions go in ikb answer; tad q unanswered says which are left. A thing
-- of that id is replaced.
-- --title  string   what it is called
-- --kind   string   its kind: thing-at-rest, thing-that-runs, thing-that-arrives, actor, place, intent or evidence
-- --level  string?  kind (the whole sort), variant (one make of it) or one (this single thing); unset reads as not known yet
-- --about  string?  what it belongs to (a subject, a component, a backlog item)
-- --id     string?  the purpose's name: two to four words in dashes, at most 24 characters - the one name its session, branch and brief carry (made from the title when not given)
-- --abbr   string?  what the words of this thing's id are abbreviated to in an agent's name (ideal-knowledge-base: ikb); ikb name reads it
SELECT
  CASE
    WHEN $kind NOT IN (
      SELECT
        id
      FROM
        kinds
    ) THEN error(
      'kind is none of: '
      || (
        SELECT
          string_agg(
            id,
            ', '
            ORDER BY
              id
          )
        FROM
          kinds
      )
    )
  END;

SELECT
  CASE
    WHEN $level IS NOT NULL
    AND $level NOT IN ('kind', 'variant', 'one') THEN error(
      'level is kind, variant or one: '
      || $level
    )
  END;

DELETE FROM things
WHERE
  id = $id;

INSERT INTO
  things (id, title, kind, level, about, abbr)
VALUES
  ($id, $title, $kind, $level, $about, $abbr);

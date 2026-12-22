-- A composed page: a page written whole by one query's md column, written by `ikb compose` and checked by `ikb compose --check` (a row of that page is replaced).
-- --page   string   where it is written: docs/composed/NAME.md, or docs/composed/FOLDER/NAME.md for a kind of page with its own folder (OVERVIEW.md for the front page)
-- --query  string   the named query that writes it (queries/QUERY.sql)
-- --about  string   the subject it answers (tad q about lists the subjects)
-- --brief  string   what the page holds, in a line
-- --param  string?  the one value the query is asked with, as --of VALUE, when one query writes many pages of a kind
DELETE FROM composed_pages
WHERE
  page = $page;

INSERT INTO
  composed_pages (page, query, about, brief, param)
VALUES
  ($page, $query, $about, $brief, $param);

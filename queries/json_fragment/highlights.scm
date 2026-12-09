; inherits: json

; Neogit's diffs highlight each hunk on its own, so JSON hunks are usually members of an
; object whose braces are outside the hunk. The json parser reads those as strings at the
; top level separated by ERROR nodes, which json's own query (above) leaves uncoloured,
; as it colours keys and values only inside a pair. Colour them by what's beside them:
; a string before a colon is a key, one after a colon or before a comma is a value.
; Tokens inside an ERROR can't be matched as ":" or ",", so its text is checked instead
(document
  (string) @property
  .
  (ERROR) @punctuation.delimiter
  (#eq? @punctuation.delimiter ":"))

; With no parent, as tree-sitter rejects a string after an ERROR inside (document) as
; impossible by the grammar
((ERROR) @punctuation.delimiter
  .
  (string) @string
  (#eq? @punctuation.delimiter ":"))

(document
  (string) @string
  .
  (ERROR) @punctuation.delimiter
  (#eq? @punctuation.delimiter ","))

; The colons, commas and brackets themselves, which are in the ERROR nodes
((ERROR) @punctuation.delimiter
  (#any-of? @punctuation.delimiter ":" ","))

((ERROR) @punctuation.bracket
  (#lua-match? @punctuation.bracket "^[][{}%s]+$"))

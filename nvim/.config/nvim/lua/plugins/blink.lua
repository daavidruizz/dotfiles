-- blink.cmp
return {
  "saghen/blink.cmp",
  opts = {
    completion = {
      -- replace the whole word when accepting mid-word,
      -- otherwise you get stuff like SEVEN_SEGMENTS_H_H
      keyword = { range = "full" },
    },
  },
}

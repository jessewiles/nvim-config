return {
  {
    dir = "~/me/pr-reviewer",
    cmd = { "PRReview", "PRClose", "PRStoryNext", "PRStoryPrev", "PRStoryTOC", "PRAsk", "PRSubmit" },
    config = function()
      require("pr-reviewer").setup({
        repos_dir = "~/boost",
      })
    end,
  },
}

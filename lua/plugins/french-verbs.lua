return {
  {
    "microlearn-university/french-verbs-nvim",
    main = "french_verbs",
    cmd = { "FrenchVerbs", "FrenchVerbsHint", "FrenchVerbsStats", "FrenchVerbsReset" },
    config = function()
      require("french_verbs").setup()
    end,
  },
}

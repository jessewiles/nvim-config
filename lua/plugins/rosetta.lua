return {
  {
    "microlearn-university/rosetta-nvim",
    cmd = {
      "Rosetta",
      "RosettaNext",
      "RosettaPrev",
      "RosettaHint",
      "RosettaCheck",
      "RosettaChat",
      "RosettaLang",
      "RosettaReset",
      "RosettaResetAll",
      "RosettaProgress",
    },
    config = function()
      require('rosetta').setup()
    end,
  },
}

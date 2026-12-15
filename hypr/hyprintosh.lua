-- Desenfoque de las superficies de Hyprintosh.
hl.layer_rule({
  name = "hyprintosh",
  match = { namespace = "^hyprintosh-.+$" },
  ignore_alpha = 0.3,
  blur = true,
  blur_popups = true,
})

-- Atajos de Hyprintosh.
hl.bind("SUPER + Space", hl.dsp.exec_cmd("qs -c hyprintosh ipc call spotlight toggle"))
hl.bind("SUPER + X", hl.dsp.exec_cmd("qs -c hyprintosh ipc call controlcenter toggle"))

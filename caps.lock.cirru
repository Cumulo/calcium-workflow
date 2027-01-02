
{} (:schema-version |1)
  :modules $ {}
    |Cumulo/cumulo-reel.calcit $ {} (:commit |59a1447484a6d5f2e67911d0410829e233fe2352)
      :ref-kind :tag
      :reference |0.5.5
      :repository |Cumulo/cumulo-reel.calcit
      :dependencies $ {} (|Cumulo/cumulo-util.calcit |0.0.75)
        |Respo/respo-message.calcit |0.5.5
        |Respo/respo-ui.calcit |0.24.2
        |Respo/respo.calcit |0.25.2
        |calcit-lang/js-ffi |0.2.59
        |calcit-lang/recollect |0.5.6
        |mvc-works/ws-edn.calcit |0.3.28
    |Cumulo/cumulo-util.calcit $ {} (:commit |436587d3ee1359b157a8c73bb9984d5b47d331cf)
      :ref-kind :tag
      :reference |0.0.75
      :repository |Cumulo/cumulo-util.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.52
    |Respo/respo-message.calcit $ {} (:commit |ccee49c790c0fd30dbc5b1331a89e6d0efc2cc3e)
      :ref-kind :tag
      :reference |0.5.5
      :repository |Respo/respo-message.calcit
      :dependencies $ {} (|Respo/respo-ui.calcit |0.24.2)
        |Respo/respo.calcit |0.25.2
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo-router.calcit $ {} (:commit |4a8189edbe86e8c595abadf892d3c29c05d86e48)
      :ref-kind :tag
      :reference |0.13.5
      :repository |Respo/respo-router.calcit
      :dependencies $ {} (|Respo/respo.calcit |0.25.2)
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo-ui.calcit $ {} (:commit |a497c2dd79546ab00edc4a7f6bda2e8f20509c4a)
      :ref-kind :tag
      :reference |0.24.2
      :repository |Respo/respo-ui.calcit
      :dependencies $ {} (|Respo/respo-router.calcit |0.13.5)
        |Respo/respo.calcit |0.25.2
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo.calcit $ {} (:commit |6d05ef49159124712d258449cbcc00230da686ae)
      :ref-kind :tag
      :reference |0.25.2
      :repository |Respo/respo.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.59
    |calcit-lang/calcit-wss $ {} (:commit |e79763af63589224faa21dcda1d1be67b5c6b1f8)
      :ref-kind :tag
      :reference |0.3.14
      :repository |calcit-lang/calcit-wss
      :dependencies $ {}
    |calcit-lang/calcit.std $ {} (:commit |ce2e264e89f77f3488ce94ff65f317e24b5d5db8)
      :ref-kind :tag
      :reference |0.10.1
      :repository |calcit-lang/calcit.std
      :dependencies $ {}
    |calcit-lang/js-ffi $ {} (:commit |b51b44bbd8c320181953c46af0f351b81ff14390)
      :ref-kind :tag
      :reference |0.2.59
      :repository |calcit-lang/js-ffi
      :dependencies $ {}
    |calcit-lang/recollect $ {} (:commit |f49f22538b98163975b63690a887f720d8c33d7f)
      :ref-kind :tag
      :reference |0.5.6
      :repository |calcit-lang/recollect
      :dependencies $ {}
    |mvc-works/ws-edn.calcit $ {} (:commit |801c4e6ad1882ad618244c70798854a15d2f2951)
      :ref-kind :tag
      :reference |0.3.28
      :repository |mvc-works/ws-edn.calcit
      :dependencies $ {} (|Cumulo/cumulo-util.calcit |0.0.75)
        |calcit-lang/js-ffi |0.2.52

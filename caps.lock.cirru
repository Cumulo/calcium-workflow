
{} (:schema-version |1)
  :modules $ {}
    |Cumulo/cumulo-reel.calcit $ {} (:commit |9b41c755e7be9de31186c6f0fedb6664681181eb)
      :ref-kind :tag
      :reference |0.5.1
      :repository |Cumulo/cumulo-reel.calcit
      :dependencies $ {} (|Cumulo/cumulo-util.calcit |0.0.75)
        |Respo/respo-message.calcit |0.5.0
        |Respo/respo-ui.calcit |0.17.1
        |Respo/respo.calcit |0.21.2
        |calcit-lang/js-ffi |0.2.57
        |calcit-lang/recollect |0.5.2
        |mvc-works/ws-edn.calcit |0.3.28
    |Cumulo/cumulo-util.calcit $ {} (:commit |436587d3ee1359b157a8c73bb9984d5b47d331cf)
      :ref-kind :tag
      :reference |0.0.75
      :repository |Cumulo/cumulo-util.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.52
    |Respo/respo-message.calcit $ {} (:commit |e0c4403889b0e2778832eef67e28301b18e56cbd)
      :ref-kind :tag
      :reference |0.5.0
      :repository |Respo/respo-message.calcit
      :dependencies $ {} (|Respo/respo-ui.calcit |0.17.0)
        |Respo/respo.calcit |0.21.0
        |calcit-lang/js-ffi |0.2.55
    |Respo/respo-router.calcit $ {} (:commit |a3eba262b2710e5bfb54c9277950010fd5768478)
      :ref-kind :tag
      :reference |0.12.42
      :repository |Respo/respo-router.calcit
      :dependencies $ {} (|Respo/respo.calcit |0.21.0)
        |calcit-lang/js-ffi |0.2.55
    |Respo/respo-ui.calcit $ {} (:commit |9bdcae77f52388f1728899ca268139cfc8977ec4)
      :ref-kind :tag
      :reference |0.17.1
      :repository |Respo/respo-ui.calcit
      :dependencies $ {} (|Respo/respo-router.calcit |0.12.42)
        |Respo/respo.calcit |0.21.2
        |calcit-lang/js-ffi |0.2.55
    |Respo/respo.calcit $ {} (:commit |c1419f2d375890a7491c3bd191cb20eb16243fcf)
      :ref-kind :tag
      :reference |0.21.2
      :repository |Respo/respo.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.55
    |calcit-lang/calcit-wss $ {} (:commit |3bba3bd6f646327261ee1bbbb0ca931e77d0c58d)
      :ref-kind :tag
      :reference |0.3.13
      :repository |calcit-lang/calcit-wss
      :dependencies $ {}
    |calcit-lang/calcit.std $ {} (:commit |c35f7431edea90e2117a65b528349dda36665150)
      :ref-kind :tag
      :reference |0.8.0
      :repository |calcit-lang/calcit.std
      :dependencies $ {}
    |calcit-lang/js-ffi $ {} (:commit |677bd7730cacf26e46af310e828405393c51a223)
      :ref-kind :tag
      :reference |0.2.57
      :repository |calcit-lang/js-ffi
      :dependencies $ {}
    |calcit-lang/recollect $ {} (:commit |229c99293a39cf30e3ea9803b4dc4960921ed8b0)
      :ref-kind :tag
      :reference |0.5.2
      :repository |calcit-lang/recollect
      :dependencies $ {}
    |mvc-works/ws-edn.calcit $ {} (:commit |801c4e6ad1882ad618244c70798854a15d2f2951)
      :ref-kind :tag
      :reference |0.3.28
      :repository |mvc-works/ws-edn.calcit
      :dependencies $ {} (|Cumulo/cumulo-util.calcit |0.0.75)
        |calcit-lang/js-ffi |0.2.52

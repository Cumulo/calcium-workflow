
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:description |) (:init-fn 'app.client/main!) (:mode :js) (:reload-fn 'app.client/reload!) (:target :browser)
      :feature-policy $ {}
      :modules $ [] |respo.calcit/ |recollect/ |respo-ui.calcit/ |ws-edn.calcit/ |cumulo-util.calcit/ |respo-message.calcit/ |cumulo-reel.calcit/ |js-ffi/
      :type-slots $ {} $ :dispatch-op 'app.schema/Op
    :server $ {} (:description |) (:init-fn 'app.server/main!) (:mode :native) (:reload-fn 'app.server/reload!) (:target :native)
      :feature-policy $ {}
      :modules $ [] |recollect/ |ws-edn.calcit/ |cumulo-util.calcit/ |cumulo-reel.calcit/ |calcit-wss/ |calcit.std/
      :type-slots $ {} $ :dispatch-op 'app.schema/Op
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            if config/dev? $ calcit.js/load-console-formatter!
            reset! app.sync.client/*on-render! $ Some render-app!
            render-app!
            connect!
            install-activity-lifecycle!
            workload-entry!
            println "|App started!"
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'on-states-change! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-states-change! (states prev) (render-app!)
          :examples $ []
          :schema $ quote $ Fn Current Previous (-> Unit) (:generics Current Previous) (:features :io :state)
        'on-store-change! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-store-change! (store prev) (render-app!)
          :examples $ []
          :schema $ quote $ Fn app.sync.client/ClientState app.sync.client/ClientState (-> Unit) (:features :io :state)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! ()
            if
              not $ js-nullish? client-errors
              let
                  hud-err! $ js-cast hud! $ Fn String JsObject (-> Unit) (:features :js-ffi)
                hud-err! |error client-errors
              let
                  hud-idle! $ js-cast hud! $ Fn String (-> Unit) (:features :js-ffi)
                hud-idle! |inactive
                clear-cache!
                reset! app.sync.client/*on-render! $ Some render-app!
                render-app!
                install-activity-lifecycle!
                ws-set-on-data! on-server-data
                println "|Code updated."
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-app! ()
            with-memo-frame $ fn () $ let
                states $ match (get @*states :states)
                  (:some value)
                    match value
                      (Map m) m
                      _ $ assert-type ({}) respo.schema/States
                  (:none)
                    assert-type ({}) respo.schema/States
                app $ match @*store
                  (:loading) (comp-offline |Loading...)
                  (:offline) (comp-offline "|No connection...")
                  (:ready store) (comp-container states store @*partitions @*resources)
              match mount-target
                (:some target) (render! target app dispatch-from-respo!)
                (:none) (raise |[Respo/render!]-expected-mount-target)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'workload-entry! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn workload-entry! () (workload/main!) (kanban-workload/main!)
          :examples $ []
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} 'NsEntry
        :doc "|Browser entry (wiring): main!/reload!, root render and watchers. Runtime lives in app.sync.client; business hooks in app.hooks.client."
        :code $ quote $ ns app.client
          :require
            respo.core :refer $ render! clear-cache! realize-ssr! div <>
            app.comp.container :refer $ comp-container comp-offline
            app.config :as config
            ws-edn.client :refer $ ws-set-on-data!
            |bottom-tip :default hud!
            |./calcit.build-errors.mjs :default client-errors
            app.workload.diff-patch :as workload
            app.feature.kanban.workload :as kanban-workload
            app.sync.client :refer $ *partitions *states *store connect! dispatch-from-respo! install-activity-lifecycle! mount-target on-server-data
            app.feature.kanban.client :refer $ *resources
            respo.memo :refer $ with-memo-frame
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        'comp-container $ %{} 'CodeEntry
          :doc "|Root view: the session Store drives routing, hot partitions drive lobby/board/settings, and the cold cache drives history and card details."
          :code $ quote $ defcomp comp-container (states store partitions resources)
            let
                session $ :session store
                router $ :router store
                router-data $ .unwrap-or (:data router) ({})
                logged-in? $ :logged-in? store
                user-view $ match (:user-id session)
                  (:some user-id)
                    partition-view partitions $ schema/PartitionKey :user user-id
                  (:none) None
                compact? $ match (user-in user-view)
                  (:some view)
                    :compact? $ :settings view
                  (:none) false
              div
                {} $ :class-name $ str-spaced css/preset css/global css/fullscreen css/column
                comp-navigation logged-in? $ :count store
                if logged-in?
                  div
                    {} $ :class-name css/expand
                    match (:name router)
                      :home $ div ({})
                        comp-lobby (>> states :lobby)
                          partition-view partitions $ schema/PartitionKey :lobby
                      :board $ match (:target router)
                        (:some board-id)
                          div ({})
                            comp-board (>> states :board)
                              partition-view partitions $ schema/PartitionKey :board board-id
                              , resources compact?
                        (:none) (<> "|No board selected")
                      :history $ div ({}) (comp-history resources user-view)
                      :profile $ div ({})
                        comp-profile
                          .unwrap $ :user store
                          , router-data
                        comp-settings user-view
                      _ $ <> $ str router
                  div ({})
                    comp-login $ >> states :login
                comp-status-color $ :color store
                if dev?
                  div ({})
                    comp-inspect |Store store $ {} (:bottom 0) (:left 0) (:max-width |100%)
                  div $ {}
                comp-session-messages $ :messages session
                if dev?
                  div ({})
                    comp-reel (:reel-length store) ({})
                  div $ {}
          :examples $ []
          :schema $ quote $ Fn respo.schema/States schema/Store
            Map schema/PartitionKey $ cumulo-reel.partition/PartitionSlot schema/PartitionView
            , app.feature.kanban.resource/Resources (-> respo.schema/Component) (:features :io :state)
        'comp-offline $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-offline (message)
            div
              {} $ :style $ .merge ui/global ui/fullscreen ui/column-dispersive
                {} $ :background-color $ site-theme
              div $ {} $ :style
                {} $ :height 0
              div $ {} $ :style
                {}
                  :background-image $ str "|url(" (site-icon) "|)"
                  :width 128
                  :height 128
                  :background-size :contain
              div
                {}
                  :style $ {} (:cursor :pointer) (:line-height |32px)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op $ -> Unit
                      -> Unit
                    d! $ app.schema/Op :effect/connect
                <> message $ {} (:font-family ui/font-fancy) (:font-size 16)
                  :color $ hsl 0 0 50
          :examples $ []
          :schema $ quote $ Fn String (-> respo.schema/Component)
        'comp-session-messages $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-session-messages (messages)
            keyed->
              {} $ :style $ {} (:position :fixed) (:top 8) (:right 8) (:z-index 1000)
              -> messages (.to-list)
                .map $ fn (entry)
                  fn-type $ Fn (Tuple String schema/MessageView) (-> respo.schema/ChildPair)
                  let
                      id $ nth entry 0
                      message $ nth entry 1
                    keyed-element id $ div
                      {}
                        :style $ {} (:padding 8) (:margin-bottom 8)
                          :background-color $ hsl 0 80 95
                          :border $ str "|1px solid " $ hsl 0 70 80
                          :border-radius 4
                          :cursor :pointer
                        :on-click $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op $ -> Unit
                            -> Unit
                          d! $ schema/Op :session/remove-message $ schema/RemoveMessage :id id
                      <> $ :text message
          :examples $ []
          :schema $ quote $ Fn (Map String schema/MessageView) (-> respo.schema/Component)
        'comp-status-color $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-status-color (color)
            div $ {} (:class-name css-status-color)
              :style $ let
                  size 24
                {} (:width size) (:height size) (:background-color color)
          :examples $ []
          :schema $ quote $ Fn String (-> respo.schema/Component)
        'css-status-color $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle css-status-color
            {} $ |$0 $ {} (:position :absolute) (:bottom 60) (:left 8) (:border-radius |50%) (:opacity 0.6) (:pointer-events :none)
          :examples $ []
          :schema $ quote String
        'site-icon $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn site-icon ()
            decode-map-as
              .unwrap $ get config/site :icon
              , 'String
          :examples $ []
          :schema $ quote $ Fn (-> String)
        'site-theme $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn site-theme ()
            decode-map-as
              .unwrap $ get config/site :theme
              , 'String
          :examples $ []
          :schema $ quote $ Fn (-> String)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.container
          :require
            respo.util.format :refer $ hsl
            respo-ui.core :as ui
            respo-ui.css :as css
            respo.core :refer $ defcomp <> >> div span button input pre keyed-> keyed-element
            respo.css :refer $ defstyle
            respo.comp.inspect :refer $ comp-inspect
            respo.comp.space :refer $ =<
            app.comp.navigation :refer $ comp-navigation
            app.comp.profile :refer $ comp-profile
            app.comp.login :refer $ comp-login
            cumulo-reel.comp.reel :refer $ comp-reel
            app.config :refer $ dev?
            app.schema :as schema
            app.config :as config
            app.feature.kanban.comp :refer $ comp-lobby comp-board comp-history comp-settings partition-view user-in
    'app.comp.login $ %{} 'FileEntry
      :defs $ {}
        'comp-login $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-login (states)
            let
                cursor $ decode-map-as
                  .unwrap-or (get states :cursor) ([])
                  List app.schema/StateKey
                state $ decode-map-as
                  .unwrap-or (get states :data) initial-state
                  Map Tag String
              div
                {} $ :class-name $ str-spaced css/flex css/center
                div ({})
                  div ({})
                    div ({})
                      input $ {} (:placeholder |Username) (:class-name css/input)
                        :value $ .unwrap-or (get state :username) |
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op $ -> Unit
                            -> Unit
                          let
                              value $ event-value e
                            d! $ schema/Op :states cursor $ assoc state :username value
                    space-y 8
                    div ({})
                      input $ {} (:placeholder |Password) (:class-name css/input)
                        :value $ .unwrap-or (get state :password) |
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op $ -> Unit
                            -> Unit
                          let
                              value $ event-value e
                            d! $ schema/Op :states cursor $ assoc state :password value
                  space-y 8
                  div
                    {} $ :style $ {} (:text-align :right)
                    span $ {} (:inner-text "|Sign up") (:class-name css/link)
                      :on-click $ on-submit
                        .unwrap-or (get state :username) |
                        .unwrap-or (get state :password) |
                        , true
                    space-x 8
                    span $ {} (:inner-text "|Log in") (:class-name css/link)
                      :on-click $ on-submit
                        .unwrap-or (get state :username) |
                        .unwrap-or (get state :password) |
                        , false
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (-> respo.schema/Component) (:features :io :state)
        'initial-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def initial-state
            {} (:username |) (:password |)
          :examples $ []
          :schema $ quote $ Map Tag String
        'on-submit $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-submit (username password signup?)
            fn (e dispatch!)
              fn-type $ Fn respo.schema/RespoEvent
                Fn schema/Op (-> Unit) (:features :state :io)
                -> Unit
              dispatch! $ if signup? (app.schema/Op :user/sign-up username password) (app.schema/Op :user/log-in username password)
              when (js-present? js/localStorage)
                let
                    storage $ browser/window-local-storage
                  storage .set-item!
                    decode-map-as
                      .unwrap $ get config/site :storage-key
                      , 'String
                    format-cirru-edn $ [] username password
              , &unit
          :examples $ []
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
              :features :io :state
            :features :io :js-ffi :state
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.login
          :require
            respo.core :refer $ defcomp <> div input button span event-value
            respo.css :refer $ defstyle
            respo.comp.space :refer $ space-x space-y
            respo.comp.inspect :refer $ comp-inspect
            respo-ui.core :as ui
            respo-ui.css :as css
            app.schema :as schema
            app.config :as config
            js-ffi.browser :as browser
    'app.comp.navigation $ %{} 'FileEntry
      :defs $ {}
        'comp-navigation $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-navigation (logged-in? count-members)
            div
              {} $ :class-name $ str-spaced css/row-center css-navigation
              div
                {}
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/Op $ -> Unit
                      -> Unit
                    d! $ app.schema/Op :router/change $ app.schema/Router :name :home :target None
                  :style $ {} $ :cursor :pointer
                <> $ decode-map-as
                  .unwrap-or (get config/site :title) |Calcium
                  , 'String
              div
                {} $ :class-name css/row-middle
                if logged-in?
                  span $ {} (:inner-text |History)
                    :style $ {} (:cursor :pointer) (:margin-right 16)
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn app.schema/Op $ -> Unit
                        -> Unit
                      d! $ app.schema/Op :router/change $ app.schema/Router :name :history :target None
                      d! $ app.schema/Op :client/load-history false
                  span $ {}
                div
                  {}
                    :style $ {} $ :cursor |pointer
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn app.schema/Op $ -> Unit
                        -> Unit
                      d! $ app.schema/Op :router/change $ app.schema/Router :name :profile :target None
                  <> $ if logged-in? |Me |Guest
                  space-x 8
                  <> $ str count-members
          :examples $ []
          :schema $ quote $ Fn Bool Number (-> respo.schema/Component)
        'css-navigation $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle css-navigation
            {} $ |$0 $ {} (:height 48) (:justify-content :space-between) (:padding "|0 16px") (:font-size 16)
              :border-bottom $ str "|1px solid " $ hsl 0 0 0 0.1
              :font-family ui/font-fancy
          :examples $ []
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.navigation
          :require
            respo.util.format :refer $ hsl
            respo-ui.css :as css
            respo-ui.core :as ui
            respo.css :refer $ defstyle
            respo.comp.space :refer $ space-x space-y
            respo.core :refer $ defcomp <> span div
            app.config :as config
    'app.comp.profile $ %{} 'FileEntry
      :defs $ {}
        'comp-profile $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-profile (user members)
            div
              {} (:class-name css/flex)
                :style $ {} $ :padding 16
              div
                {} (:class-name css/font-fancy)
                  :style $ {} (:font-size 32) (:font-weight 100)
                <> $ str "|Hello! " $ :name user
              space-y 16
              div
                {} $ :class-name css/row
                <> |Members:
                space-x 8
                list->
                  {} $ :class-name css/row
                  -> members (.to-list)
                    map $ fn (pair)
                      let[] (k username) pair $ [] k $ div
                        {} $ :class-name css-member-label
                        match
                          app.schema/decode-optional-string (Some username) |profile.members
                          (:ok name-option)
                            <> $ .unwrap-or name-option |
                          (:err detail)
                            raise $ str |Invalid-profile-member: detail
              space-y 48
              div ({})
                button
                  {} (:class-name css/button)
                    :on-click $ fn (e d!)
                      js/location.replace $ str js/location.origin |?time= $ js/Date.now
                      , &unit
                  <> |Refresh
                space-x 8
                button
                  {} (:class-name css/button)
                    :style $ {} (:color :red) (:border-color :red)
                    :on-click $ fn (e dispatch!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op $ -> Unit
                        -> Unit
                      dispatch! $ app.schema/Op :user/log-out
                      js/localStorage.removeItem $ .unwrap $ get config/site :storage-key
                      , &unit
                  <> "|Log out"
          :examples $ []
          :schema $ quote $ Fn schema/UserView (Map K V) (-> respo.schema/Component) (:generics K V) (:features :js-ffi)
        'css-member-label $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle css-member-label
            {} $ |$0 $ {} (:padding "|0 8px")
              :border $ str "|1px solid " $ hsl 0 0 80
              :border-radius |16px
              :margin "|0 4px"
          :examples $ []
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.profile
          :require
            respo.util.format :refer $ hsl
            app.schema :as schema
            respo-ui.core :as ui
            respo-ui.css :as css
            respo.core :refer $ defcomp list-> <> span div button
            respo.css :refer $ defstyle
            respo.comp.space :refer $ space-x space-y
            app.config :as config
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'SiteValue $ %{} 'CodeEntry
          :doc "|The existing site Map stores textual settings and a numeric port. This union preserves that Map representation and its raw primitive values; field-specific readers still validate their expected types."
          :code $ quote $ defunion SiteValue String Number
          :examples $ []
          :schema $ quote UnionDef
        'dev? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def dev?
            = |dev $ .unwrap-or (get-env |mode) |release
          :examples $ []
          :schema $ quote Bool
        'site $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def site
            {} (:port 5021) (:title |Calcium) (:icon |https://cdn.tiye.me/logo/cumulo.png) (:theme |#eeeeff) (:storage-key |calcium-storage) (:storage-file |storage.cirru)
          :examples $ []
          :schema $ quote $ Map Tag SiteValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.config
    'app.feature.kanban.client $ %{} 'FileEntry
      :defs $ {}
        '*resources $ %{} 'CodeEntry
          :doc "|Cold callback cache: fetched history pages and open card details."
          :code $ quote $ defref *resources resource/empty-resources
          :examples $ []
          :schema $ quote $ Ref resource/Resources
        'dispatch-client! $ %{} 'CodeEntry
          :doc "|Handle Kanban client-local operations; returns false for operations that should go to the server."
          :code $ quote $ defn dispatch-client! (op)
            match op
              (:client/load-history append?)
                do
                  send-query! $ resource/begin-history-query @*resources append?
                  , true
              (:client/close-card card-id)
                do
                  reset! *resources $ resource/close-detail @*resources card-id
                  , true
              (:client/open-card board-id card-id)
                do
                  send-query! $ resource/begin-detail-query @*resources board-id card-id
                  , true
              _ false
          :examples $ []
          :schema $ quote $ Fn schema/Op (-> Bool) (:features :state)
        'on-partition-drop! $ %{} 'CodeEntry
          :doc "|Dropping the private user partition (logout, revoked access) clears cached private cold data."
          :code $ quote $ defn on-partition-drop! (key)
            match key
              (:user _user-id) (reset! *resources resource/empty-resources)
              _ &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/PartitionKey (-> Unit) (:features :state)
        'receive-reply! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn receive-reply! (request-id reply)
            swap! *resources $ fn (resources)
              fn-type $ Fn resource/Resources $ -> resource/Resources
              resource/receive-reply resources request-id reply
            , &unit
          :examples $ []
          :schema $ quote $ Fn String schema/QueryReply (-> Unit) (:features :state)
        'refresh-stale-details! $ %{} 'CodeEntry
          :doc "|After a board update, refetch only open card details whose hot detail-rev moved forward."
          :code $ quote $ defn refresh-stale-details! (key partitions)
            match key
              (:board _board-id)
                match (get partitions key)
                  (:some raw-slot)
                    match
                      :view $ assert-type raw-slot $ cumulo-reel.partition/PartitionSlot schema/PartitionView
                      (:board board)
                        each (resource/stale-details @*resources board)
                          fn (card-id)
                            fn-type $ Fn String $ -> Unit
                            send-query! $ resource/begin-detail-query @*resources (:id board) card-id
                      _ &unit
                  (:none) &unit
              _ &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/PartitionKey
            Map schema/PartitionKey $ cumulo-reel.partition/PartitionSlot schema/PartitionView
            -> Unit
            :features :state
        'send-query! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn send-query! (request)
            reset! *resources $ :resources request
            ws-send! $ schema/ClientMessage :query (:request-id request) (:query request)
          :examples $ []
          :schema $ quote $ Fn resource/QueryRequest (-> Unit) (:features :state)
      :ns $ %{} 'NsEntry
        :doc "|Kanban browser-side business state: the cold resource cache and client-local operations."
        :code $ quote $ ns app.feature.kanban.client
          :require (app.schema :as schema)
            ws-edn.client :refer $ ws-send!
            app.feature.kanban.resource :as resource
    'app.feature.kanban.comp $ %{} 'FileEntry
      :defs $ {}
        'board-in $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn board-in (view-option)
            match view-option
              (:some view)
                match view
                  (:board board) (Some board)
                  _ None
              (:none) None
          :examples $ []
          :schema $ quote $ Fn (Option schema/PartitionView)
            -> $ Option app.feature.kanban.schema/Board
        'comp-board $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-board (states view-option resources compact?)
            match (board-in view-option)
              (:some board)
                let
                    columns $ board-columns board
                    column-ids $ map columns $ fn (column)
                      fn-type $ Fn app.feature.kanban.schema/Column $ -> String
                      :id column
                  div
                    {} $ :style $ {} (:padding 16)
                    div
                      {} $ :class-name css/row-middle
                      span $ {} (:class-name css/link) (:inner-text "|← Boards")
                        :on-click $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op $ -> Unit
                            -> Unit
                          d! $ route-op :home None
                      space-x 12
                      <> (:title board)
                        {} (:font-size 22) (:font-family "|Josefin Sans, sans-serif")
                    space-y 12
                    keyed->
                      {} $ :style $ {} (:display :flex) (:align-items :flex-start) (:gap 12) (:overflow-x :auto)
                      map-indexed columns $ fn (index column)
                        fn-type $ Fn Number app.feature.kanban.schema/Column $ -> respo.schema/ChildPair
                        keyed-element (:id column)
                          div
                            {} $ :style $ {} (:width 240) (:flex-shrink 0) (:padding 8) (:border-radius 8)
                              :background-color $ hsl 220 20 96
                            div
                              {} $ :style $ {} (:font-weight :bold) (:margin-bottom 8)
                              <> $ str (:title column) "| · " $ .len
                                column-cards board $ :id column
                            keyed-> ({})
                              map
                                column-cards board $ :id column
                                fn (card)
                                  fn-type $ Fn app.feature.kanban.schema/Card $ -> respo.schema/ChildPair
                                  keyed-component (:id card)
                                    comp-card board card
                                      nth column-ids $ - index 1
                                      nth column-ids $ + index 1
                                      , compact?
                            comp-draft-input
                              >> states $ to-tag $ :id column
                              , "|New card" $ fn (title)
                                kanban-op $ app.feature.kanban.schema/KanbanOp :card/add (:id board) (:id column) title
                    keyed-> ({})
                      ->
                        map-entries $ :details resources
                        map $ fn (pair)
                          fn-type $ Fn (MapEntry String app.feature.kanban.resource/DetailResource) (-> respo.schema/ChildPair)
                          let
                              raw-card-id $ :key pair
                              raw-resource $ :value pair
                            let
                                card-id $ assert-type raw-card-id String
                              keyed-component card-id $ comp-card-detail
                                >> states $ to-tag $ str |detail- card-id
                                , board card-id $ assert-type raw-resource app.feature.kanban.resource/DetailResource
              (:none)
                div
                  {} $ :style $ {} (:padding 16)
                  <> $ if (missing-view? view-option) "|Board not found." "|Loading board..."
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (Option schema/PartitionView) app.feature.kanban.resource/Resources Bool (-> respo.schema/Component)
        'comp-card $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-card (board card prev-column next-column compact?)
            let
                board-id $ :id board
                card-id $ :id card
                tool $ fn (label op)
                  fn-type $ Fn String schema/Op $ -> respo.schema/Element
                  span $ {} (:inner-text label) (:class-name css/link)
                    :style $ {} (:margin-left 6) (:font-size 12)
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op $ -> Unit
                        -> Unit
                      d! op
              div
                {} $ :style $ {} (:background-color :white) (:border-radius 6) (:margin-bottom 6)
                  :padding $ if compact? "|4px 8px" "|8px 10px"
                  :border $ str "|1px solid " $ hsl 0 0 86
                div
                  {}
                    :style $ {} $ :cursor :pointer
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op $ -> Unit
                        -> Unit
                      d! $ schema/Op :client/open-card board-id card-id
                  <> $ :title card
                div
                  {} $ :class-name css/row-middle
                  match prev-column
                    (:some column-id)
                      tool "|←" $ kanban-op $ app.feature.kanban.schema/KanbanOp :card/move board-id card-id column-id
                    (:none)
                      span $ {}
                  tool "|↑" $ kanban-op $ app.feature.kanban.schema/KanbanOp :card/shift board-id card-id -1
                  tool "|↓" $ kanban-op $ app.feature.kanban.schema/KanbanOp :card/shift board-id card-id 1
                  match next-column
                    (:some column-id)
                      tool "|→" $ kanban-op $ app.feature.kanban.schema/KanbanOp :card/move board-id card-id column-id
                    (:none)
                      span $ {}
                  tool "|×" $ kanban-op $ app.feature.kanban.schema/KanbanOp :card/remove board-id card-id
                  if
                    > (:detail-rev card) 0
                    <>
                      str "|rev " $ :detail-rev card
                      {} (:margin-left 8) (:font-size 11)
                        :color $ hsl 0 0 65
                    span $ {}
          :examples $ []
          :schema $ quote $ Fn app.feature.kanban.schema/Board app.feature.kanban.schema/Card (Option String) (Option String) Bool (-> respo.schema/Component)
        'comp-card-detail $ %{} 'CodeEntry
          :doc "|Card detail panel fed by the cold cache; shows cached content revision next to the hot detail-rev so staleness is visible."
          :code $ quote $ defcomp comp-card-detail (states board card-id resource)
            let
                cursor $ decode-map-as
                  .unwrap-or (get states :cursor) ([])
                  List app.schema/StateKey
                draft-option $ get states :data
                card-option $ get (:cards board) card-id
                hot-rev $ match card-option
                  (:some raw)
                    :detail-rev $ assert-type raw app.feature.kanban.schema/Card
                  (:none) 0
                title $ match card-option
                  (:some raw)
                    :title $ assert-type raw app.feature.kanban.schema/Card
                  (:none) card-id
                cached-text $ match (:detail resource)
                  (:some detail) (:description detail)
                  (:none) |
                text $ match draft-option
                  (:some draft) (draft-string-or draft cached-text)
                  (:none) cached-text
              div
                {} $ :style $ {} (:position :fixed) (:right 16) (:top 64) (:width 320) (:padding 12) (:background-color :white) (:border-radius 8) (:z-index 10)
                  :box-shadow $ str "|0 2px 12px " $ hsl 0 0 0 0.15
                div
                  {} $ :class-name css/row-parted
                  <> title $ {} $ :font-weight :bold
                  span $ {} (:class-name css/link) (:inner-text |Close)
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op $ -> Unit
                        -> Unit
                      d! $ schema/Op :client/close-card card-id
                div
                  {} $ :style $ {} (:font-size 12)
                    :color $ hsl 0 0 55
                    :margin "|6px 0"
                  <> $ str "|cold rev "
                    match (:detail resource)
                      (:some detail)
                        str $ :rev detail
                      (:none) |-
                    , "| / hot rev " hot-rev $ cond
                        :missing? resource
                        , "| · missing"
                      (:loading? resource) "| · loading"
                      true |
                textarea $ {} (:class-name css/textarea) (:value text) (:placeholder "|Description lives in cold storage")
                  :style $ {} (:width |100%) (:min-height 120)
                  :on-input $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op $ -> Unit
                      -> Unit
                    d! $ schema/Op :states cursor $ event-value e
                space-y 8
                button $ {} (:class-name css/button) (:inner-text |Save)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op $ -> Unit
                      -> Unit
                    d! $ kanban-op $ app.feature.kanban.schema/KanbanOp :card/edit-detail (:id board) card-id text
                    d! $ schema/Op :states cursor None
          :examples $ []
          :schema $ quote $ Fn respo.schema/States app.feature.kanban.schema/Board String app.feature.kanban.resource/DetailResource (-> respo.schema/Component)
        'comp-draft-input $ %{} 'CodeEntry
          :doc "|Small text input keeping its draft in Respo component state and submitting one domain operation."
          :code $ quote $ defcomp comp-draft-input (states placeholder on-submit)
            let
                cursor $ decode-map-as
                  .unwrap-or (get states :cursor) ([])
                  List app.schema/StateKey
                draft $ decode-map-as
                  .unwrap-or (get states :data) |
                  , 'String
              div
                {} $ :class-name css/row-middle
                input $ {} (:class-name css/input) (:placeholder placeholder) (:value draft)
                  :style $ {} (:min-width 80) (:flex 1)
                  :on-input $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op $ -> Unit
                      -> Unit
                    d! $ schema/Op :states cursor $ event-value e
                space-x 6
                button $ {} (:class-name css/button) (:inner-text |Add)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op $ -> Unit
                      -> Unit
                    when
                      not $ blank? draft
                      d! $ on-submit draft
                      d! $ schema/Op :states cursor |
                    , &unit
          :examples $ []
          :schema $ quote $ Fn respo.schema/States String
            Fn String $ -> schema/Op
            -> respo.schema/Component
        'comp-history $ %{} 'CodeEntry
          :doc "|Personal history from cold pages. The private hot partition only announces history-rev, so new events show as a count until the user loads them."
          :code $ quote $ defcomp comp-history (resources user-option)
            let
                history $ :history resources
                hot-rev $ match (user-in user-option)
                  (:some view) (:history-rev view)
                  (:none) 0
                unseen $ - hot-rev $ :history-rev history
              div
                {} $ :style $ {} (:padding 16) (:max-width 640)
                div
                  {} $ :class-name css/row-parted
                  <> "|My history" $ {} $ :font-size 22
                  button $ {} (:class-name css/button)
                    :inner-text $ cond
                        :loading? history
                        , |Loading...
                      (not (:loaded? history))
                        , |Load
                      (> unseen 0) (str "|Load " unseen "| new")
                      true |Refresh
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op $ -> Unit
                        -> Unit
                      d! $ schema/Op :client/load-history false
                space-y 12
                keyed->
                  {} $ :class-name css/column
                  map (:items history)
                    fn (event)
                      fn-type $ Fn app.feature.kanban.schema/HistoryEvent $ -> respo.schema/ChildPair
                      keyed-element (:id event)
                        div
                          {} $ :style $ {} (:padding "|6px 0")
                            :border-bottom $ str "|1px solid " $ hsl 0 0 92
                          <> $ :summary event
                          space-x 8
                          <>
                            str $ :kind event
                            {} (:font-size 11)
                              :color $ hsl 0 0 60
                match (:next-cursor history)
                  (:some _cursor)
                    div
                      {} $ :style $ {} (:margin-top 12)
                      button $ {} (:class-name css/button) (:inner-text "|Load older")
                        :on-click $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op $ -> Unit
                            -> Unit
                          d! $ schema/Op :client/load-history true
                  (:none)
                    span $ {}
          :examples $ []
          :schema $ quote $ Fn app.feature.kanban.resource/Resources (Option schema/PartitionView) (-> respo.schema/Component)
        'comp-lobby $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-lobby (states view-option)
            div
              {} $ :style $ {} (:padding 16)
              match (lobby-in view-option)
                (:some lobby)
                  div ({})
                    div
                      {} (:class-name css/font-fancy)
                        :style $ {} (:font-size 24) (:margin-bottom 12)
                      <> |Boards
                    keyed->
                      {} $ :class-name css/column
                      ->
                        map-entries $ :boards lobby
                        map $ fn (pair)
                          fn-type $ Fn (MapEntry String app.feature.kanban.schema/BoardBrief) (-> respo.schema/ChildPair)
                          let
                              raw-id $ :key pair
                              raw-brief $ :value pair
                            let
                                brief $ assert-type raw-brief app.feature.kanban.schema/BoardBrief
                              keyed-element (:id brief)
                                div
                                  {} (:class-name css/row-middle)
                                    :style $ {} (:padding "|8px 12px") (:margin-bottom 6) (:cursor :pointer) (:border-radius 6)
                                      :border $ str "|1px solid " $ hsl 0 0 88
                                    :on-click $ fn (e d!)
                                      fn-type $ Fn respo.schema/RespoEvent
                                        Fn schema/Op $ -> Unit
                                        -> Unit
                                      d! $ route-op :board $ Some (:id brief)
                                  <> $ :title brief
                                  space-x 8
                                  <>
                                    str (:card-count brief) "| cards"
                                    {}
                                      :color $ hsl 0 0 60
                                      :font-size 12
                    space-y 8
                    comp-draft-input (>> states :new-board) "|New board title" $ fn (title)
                      kanban-op $ app.feature.kanban.schema/KanbanOp :board/create title
                    space-y 16
                    div
                      {} $ :style $ {}
                        :color $ hsl 0 0 50
                      <> $ str "|Online: " $ join-string
                        map-list-kv (:online lobby)
                          fn (_id name)
                            fn-type $ Fn String String $ -> String
                            , name
                        , "|, "
                (:none) (<> "|Loading lobby...")
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (Option schema/PartitionView) (-> respo.schema/Component)
        'comp-settings $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-settings (user-option)
            match (user-in user-option)
              (:some view)
                let
                    settings $ :settings view
                  div
                    {} $ :style $ {} (:padding "|0 16px 16px")
                    div
                      {} $ :class-name css/row-middle
                      <> "|Settings (synced to all your tabs)"
                    space-y 8
                    div
                      {} $ :class-name css/row-middle
                      button $ {} (:class-name css/button)
                        :inner-text $ if (:compact? settings) "|Compact cards: on" "|Compact cards: off"
                        :on-click $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op $ -> Unit
                            -> Unit
                          d! $ kanban-op $ app.feature.kanban.schema/KanbanOp :settings/toggle-compact
                      space-x 12
                      keyed-> ({})
                        map ([] |#2a8bd6 |#d6542a |#2ab36b |#8a4bd6)
                          fn (color)
                            keyed-element color $ span $ {}
                              :style $ {} (:display :inline-block) (:width 20) (:height 20) (:margin-right 6) (:border-radius 10) (:cursor :pointer) (:background-color color)
                                :outline $ if
                                  = color $ :accent settings
                                  , "|2px solid #333" |none
                              :on-click $ fn (e d!)
                                fn-type $ Fn respo.schema/RespoEvent
                                  Fn schema/Op $ -> Unit
                                  -> Unit
                                d! $ kanban-op $ app.feature.kanban.schema/KanbanOp :settings/set-accent color
              (:none)
                span $ {}
          :examples $ []
          :schema $ quote $ Fn (Option schema/PartitionView) (-> respo.schema/Component)
        'draft-string-or $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn draft-string-or (draft fallback)
            if (string? draft) (assert-type draft String) fallback
          :examples $ []
          :schema $ quote $ Fn Dynamic String (-> String) (:open :decode)
        'kanban-op $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn kanban-op (op) (schema/Op :kanban op)
          :examples $ []
          :schema $ quote $ Fn app.feature.kanban.schema/KanbanOp (-> schema/Op)
        'lobby-in $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn lobby-in (view-option)
            match view-option
              (:some view)
                match view
                  (:lobby lobby) (Some lobby)
                  _ None
              (:none) None
          :examples $ []
          :schema $ quote $ Fn (Option schema/PartitionView)
            -> $ Option app.feature.kanban.schema/LobbyView
        'missing-view? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn missing-view? (view-option)
            match view-option
              (:some view)
                match view
                  (:missing) true
                  _ false
              (:none) false
          :examples $ []
          :schema $ quote $ Fn (Option schema/PartitionView) (-> Bool)
        'partition-view $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn partition-view (partitions key)
            match (get partitions key)
              (:some raw-slot)
                Some $ :view $ assert-type raw-slot (cumulo-reel.partition/PartitionSlot schema/PartitionView)
              (:none) None
          :examples $ []
          :schema $ quote $ Fn
            Map schema/PartitionKey $ cumulo-reel.partition/PartitionSlot schema/PartitionView
            , schema/PartitionKey
              -> $ Option schema/PartitionView
        'route-op $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn route-op (name target)
            schema/Op :router/change $ schema/Router :name name :target target
          :examples $ []
          :schema $ quote $ Fn Tag (Option String) (-> schema/Op)
        'user-in $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn user-in (view-option)
            match view-option
              (:some view)
                match view
                  (:user user) (Some user)
                  _ None
              (:none) None
          :examples $ []
          :schema $ quote $ Fn (Option schema/PartitionView)
            -> $ Option app.feature.kanban.schema/UserHotView
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.feature.kanban.comp
          :require
            respo.core :refer $ defcomp <> >> div span button input textarea keyed-> keyed-element keyed-component event-value
            respo.comp.space :refer $ space-x space-y
            respo.util.format :refer $ hsl
            respo-ui.css :as css
            app.schema :as schema
            app.feature.kanban.updater :refer $ board-columns column-cards
    'app.feature.kanban.resource $ %{} 'FileEntry
      :defs $ {}
        'DetailResource $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct DetailResource (:board-id String)
            :detail $ Option app.feature.kanban.schema/CardDetail
            :missing? Bool
            :loading? Bool
          :examples $ []
          :schema $ quote StructDef
        'HistoryResource $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct HistoryResource
            :items $ List app.feature.kanban.schema/HistoryEvent
            :next-cursor $ Option Number
            :history-rev Number
            :loaded? Bool
            :loading? Bool
          :examples $ []
          :schema $ quote StructDef
        'QueryRequest $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct QueryRequest (:resources app.feature.kanban.resource/Resources) (:request-id String) (:query app.schema/Query)
          :examples $ []
          :schema $ quote StructDef
        'QueryTarget $ %{} 'CodeEntry
          :doc "|What a pending request id will update: the history list (append or replace) or one open card detail."
          :code $ quote $ defenum QueryTarget (:history Bool) (:detail String)
          :examples $ []
          :schema $ quote EnumDef
        'Resources $ %{} 'CodeEntry
          :doc "|Cold data the browser has fetched. Only open card details are kept; history pages accumulate until history-rev announces newer events."
          :code $ quote $ defstruct Resources (:history app.feature.kanban.resource/HistoryResource)
            :details $ Map String app.feature.kanban.resource/DetailResource
            :pending $ Map String app.feature.kanban.resource/QueryTarget
            :counter Number
          :examples $ []
          :schema $ quote StructDef
        'begin-detail-query $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn begin-detail-query (resources board-id card-id)
            let
                request-id $ str |q $ inc (:counter resources)
                current $ match
                  get (:details resources) card-id
                  (:some existing) existing
                  (:none)
                    DetailResource :board-id board-id :detail None :missing? false :loading? false
                pending $ without-target (:pending resources)
                  fn (item)
                    match item
                      (:history _) false
                      (:detail id) (= id card-id)
              QueryRequest :request-id request-id :query (Query :card-detail board-id card-id) :resources $ struct-with resources
                :counter $ inc $ :counter resources
                :pending $ assoc pending request-id $ QueryTarget :detail card-id
                :details $ assoc (:details resources) card-id $ struct-with current (:loading? true)
          :examples $ []
          :schema $ quote $ Fn Resources String String (-> QueryRequest)
        'begin-history-query $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn begin-history-query (resources append?)
            let
                history $ :history resources
                request-id $ str |q $ inc (:counter resources)
                target $ QueryTarget :history append?
                pending $ without-target (:pending resources)
                  fn (item)
                    match item
                      (:history _) true
                      (:detail _) false
              QueryRequest :request-id request-id :query
                Query :history
                  if append? (:next-cursor history) None
                  , 20
                , :resources $ struct-with resources
                  :counter $ inc $ :counter resources
                  :pending $ assoc pending request-id target
                  :history $ struct-with history $ :loading? true
          :examples $ []
          :schema $ quote $ Fn Resources Bool (-> QueryRequest)
        'close-detail $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn close-detail (resources card-id)
            struct-with resources
              :details $ dissoc (:details resources) card-id
              :pending $ without-target (:pending resources)
                fn (item)
                  match item
                    (:history _) false
                    (:detail id) (= id card-id)
          :examples $ []
          :schema $ quote $ Fn Resources String (-> Resources)
        'empty-resources $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def empty-resources
            Resources :history
              HistoryResource :items ([]) :next-cursor None :history-rev 0 :loaded? false :loading? false
              , :details ({}) :pending ({}) :counter 0
          :examples $ []
          :schema $ quote Resources
        'receive-reply $ %{} 'CodeEntry
          :doc "|Apply a reply only if its request id is still pending; closed panels, superseded requests and older content revisions are ignored."
          :code $ quote $ defn receive-reply (resources request-id reply)
            match
              get (:pending resources) request-id
              (:none) resources
              (:some target)
                let
                    base $ struct-with resources $ :pending
                      dissoc (:pending resources) request-id
                  match target
                    (:history append?)
                      let
                          history $ :history base
                        match reply
                          (:history page)
                            struct-with base $ :history $ struct-with history
                              :items $ if append?
                                concat (:items history) (:items page)
                                :items page
                              :next-cursor $ :next-cursor page
                              :history-rev $ :history-rev page
                              :loaded? true
                              :loading? false
                          _ $ struct-with base $ :history
                            struct-with history $ :loading? false
                    (:detail card-id)
                      match
                        get (:details base) card-id
                        (:none) base
                        (:some current)
                          let
                              update! $ fn (next)
                                fn-type $ Fn DetailResource $ -> Resources
                                struct-with base $ :details $ assoc (:details base) card-id next
                            match reply
                              (:card-detail detail)
                                if
                                  match (:detail current)
                                    (:some existing)
                                      < (:rev detail) (:rev existing)
                                    (:none) false
                                  update! $ struct-with current $ :loading? false
                                  update! $ struct-with current
                                    :detail $ Some detail
                                    :missing? false
                                    :loading? false
                              (:missing _)
                                update! $ struct-with current (:missing? true) (:loading? false)
                              _ $ update! $ struct-with current (:loading? false)
          :examples $ []
          :schema $ quote $ Fn Resources String QueryReply (-> Resources)
          :tests $ [] $ %{} 'TestEntry (:name |stale-and-versioned-replies)
            :code $ quote $ let
                detail $ fn (rev text)
                  fn-type $ Fn Number String $ -> CardDetail
                  CardDetail :card-id |c1 :board-id |b1 :rev rev :description text :updated-at 0
                r1 $ begin-detail-query empty-resources |b1 |c1
                r2 $ begin-detail-query (:resources r1) |b1 |c1
                late $ receive-reply (:resources r2) (:request-id r1)
                  QueryReply :card-detail $ detail 1 |old
                fresh $ receive-reply (:resources r2) (:request-id r2)
                  QueryReply :card-detail $ detail 2 |new
                r3 $ begin-detail-query fresh |b1 |c1
                older $ receive-reply (:resources r3) (:request-id r3)
                  QueryReply :card-detail $ detail 1 |older
                closed $ receive-reply
                  close-detail (:resources r3) |c1
                  :request-id r3
                  QueryReply :card-detail $ detail 3 |x
                description $ fn (resources)
                  fn-type $ Fn Resources $ -> (Option String)
                  match
                    get (:details resources) |c1
                    (:some resource)
                      match (:detail resource)
                        (:some d)
                          Some $ :description d
                        (:none) None
                    (:none) None
                h1 $ begin-history-query empty-resources false
                page $ app.feature.kanban.schema/HistoryPage :items ([]) :next-cursor (Some 3) :history-rev 5
                h-done $ receive-reply (:resources h1) (:request-id h1) (QueryReply :history page)
                h2 $ begin-history-query h-done true
              assert= None $ description late
              assert= (Some |new) (description fresh)
              assert= (Some |new) (description older)
              assert= None $ description closed
              assert= (Query :history None 20) (:query h1)
              assert= 5 $ :history-rev $ :history h-done
              assert=
                Query :history (Some 3) 20
                :query h2
              assert= 1 $ .len $ :pending (:resources h2)
            :tags $ #{} :client :kanban :server
        'stale-details $ %{} 'CodeEntry
          :doc "|Open card details whose hot detail-rev moved past the cached content revision; only these are refetched, unused content is never downloaded."
          :code $ quote $ defn stale-details (resources board)
            ->
              map-entries $ :details resources
              filter $ fn (pair)
                fn-type $ Fn (MapEntry String DetailResource) (-> Bool)
                let
                    raw-card-id $ :key pair
                    raw-resource $ :value pair
                  let
                      card-id $ assert-type raw-card-id String
                      resource $ assert-type raw-resource DetailResource
                    and
                      = (:board-id resource) (:id board)
                      not $ :loading? resource
                      match
                        get (:cards board) card-id
                        (:none) false
                        (:some raw-card)
                          let
                              hot-rev $ :detail-rev $ assert-type raw-card app.feature.kanban.schema/Card
                            match (:detail resource)
                              (:some detail)
                                > hot-rev $ :rev detail
                              (:none) false
              map $ fn (pair)
                fn-type $ Fn (MapEntry String DetailResource) (-> String)
                :key pair
          :examples $ []
          :schema $ quote $ Fn Resources app.feature.kanban.schema/Board
            -> $ List String
        'without-target $ %{} 'CodeEntry
          :doc "|Forget older requests for the same target so their late replies are ignored."
          :code $ quote $ defn without-target (pending matches?)
            .filter-map-kv pending $ fn (id target)
              fn-type $ Fn String QueryTarget $ -> (MapEntryDecision String QueryTarget)
              if (matches? target) (MapEntryDecision :drop) (MapEntryDecision :keep id target)
          :examples $ []
          :schema $ quote $ Fn (Map String QueryTarget)
            Fn QueryTarget $ -> Bool
            -> $ Map String QueryTarget
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.feature.kanban.resource
          :require
            app.feature.kanban.schema :refer $ CardDetail
            app.schema :refer $ Query QueryReply
    'app.feature.kanban.schema $ %{} 'FileEntry
      :defs $ {}
        'Board $ %{} 'CodeEntry
          :doc "|Hot board state shared by every authorized subscriber of the board partition."
          :code $ quote $ defstruct Board (:id String) (:title String) (:created-at Number)
            :columns $ Map String app.feature.kanban.schema/Column
            :cards $ Map String app.feature.kanban.schema/Card
          :examples $ []
          :schema $ quote StructDef
        'BoardBrief $ %{} 'CodeEntry (:doc "|Bounded lobby summary of one board.")
          :code $ quote $ defstruct BoardBrief (:id String) (:title String) (:card-count Number)
          :examples $ []
          :schema $ quote StructDef
        'Card $ %{} 'CodeEntry
          :doc "|Hot card summary. The description lives in cold storage; detail-rev tells clients when a cached detail is stale."
          :code $ quote $ defstruct Card (:id String) (:column-id String) (:rank Number) (:title String) (:detail-rev Number) (:updated-at Number) (:updated-by String)
          :examples $ []
          :schema $ quote StructDef
        'CardDetail $ %{} 'CodeEntry
          :doc "|Cold card content. rev matches Card :detail-rev after the same committed operation."
          :code $ quote $ defstruct CardDetail (:card-id String) (:board-id String) (:rev Number) (:description String) (:updated-at Number)
          :examples $ []
          :schema $ quote StructDef
        'ColdEffects $ %{} 'CodeEntry
          :doc "|Cold writes derived purely from one committed domain operation."
          :code $ quote $ defstruct ColdEffects
            :history $ List app.feature.kanban.schema/HistoryEvent
            :details $ List app.feature.kanban.schema/CardDetail
          :examples $ []
          :schema $ quote StructDef
        'ColdStore $ %{} 'CodeEntry
          :doc "|Cold data kept outside the hot Db and the Reel: append-only per-user history and versioned card details. Swap for a database-backed store without touching partition sync."
          :code $ quote $ defstruct ColdStore
            :history $ Map String $ List app.feature.kanban.schema/HistoryEvent
            :details $ Map String app.feature.kanban.schema/CardDetail
          :examples $ []
          :schema $ quote StructDef
        'Column $ %{} 'CodeEntry
          :doc "|One Kanban column ordered by a numeric rank field, so reordering changes leaves instead of list positions."
          :code $ quote $ defstruct Column (:id String) (:title String) (:rank Number)
          :examples $ []
          :schema $ quote StructDef
        'HistoryEvent $ %{} 'CodeEntry
          :doc "|Cold, append-only personal operation history entry."
          :code $ quote $ defstruct HistoryEvent (:id String) (:time Number) (:user-id String) (:kind Tag) (:board-id String) (:summary String)
          :examples $ []
          :schema $ quote StructDef
        'HistoryPage $ %{} 'CodeEntry
          :doc "|Newest-first page of personal history. next-cursor is an exclusive index into the append-only log, stable under appends."
          :code $ quote $ defstruct HistoryPage
            :items $ List app.feature.kanban.schema/HistoryEvent
            :next-cursor $ Option Number
            :history-rev Number
          :examples $ []
          :schema $ quote StructDef
        'KanbanOp $ %{} 'CodeEntry
          :doc "|Business operations of the Kanban demo. The acting user always comes from the session; payloads only name target ids and values."
          :code $ quote $ defenum KanbanOp (:board/create String) (:board/rename String String) (:column/add String String) (:card/add String String String) (:card/rename String String String) (:card/move String String String) (:card/shift String String Number) (:card/remove String String) (:card/edit-detail String String String) (:settings/toggle-compact) (:settings/set-accent String)
          :examples $ []
          :schema $ quote EnumDef
        'LobbyView $ %{} 'CodeEntry
          :doc "|Public hot partition: board briefs and online user names keyed by user id."
          :code $ quote $ defstruct LobbyView
            :boards $ Map String app.feature.kanban.schema/BoardBrief
            :online $ Map String String
          :examples $ []
          :schema $ quote StructDef
        'UserHotView $ %{} 'CodeEntry
          :doc "|Private hot partition of one user. history-rev only announces that cold history changed; events are fetched by query."
          :code $ quote $ defstruct UserHotView (:id String) (:name String) (:settings app.feature.kanban.schema/UserSettings) (:history-rev Number)
          :examples $ []
          :schema $ quote StructDef
        'UserSettings $ %{} 'CodeEntry
          :doc "|Personal hot preferences synchronized to every connection of the same user."
          :code $ quote $ defstruct UserSettings (:compact? Bool) (:accent String)
          :examples $ []
          :schema $ quote StructDef
        'decode-cold-store $ %{} 'CodeEntry
          :doc "|Validate persisted cold storage before it is used for queries."
          :code $ quote $ defn decode-cold-store (data)
            match
              try-decode-map-as (struct-tree-input data) 'app.feature.kanban.schema/ColdStore
              (:ok store) (Result :ok store)
              (:err detail)
                Result :err $ DatabaseDecodeError :invalid |cold detail
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result ColdStore DatabaseDecodeError
            :generics Input
            :open :decode
        'decode-kanban-op $ %{} 'CodeEntry
          :doc "|Validate one untrusted Kanban operation payload before it reaches the reducer."
          :code $ quote $ defn decode-kanban-op (data)
            match (try-decode-map-as data 'app.feature.kanban.schema/KanbanOp)
              (:ok op) (Result :ok op)
              (:err detail)
                app.schema/invalid-message $ str "|Invalid Kanban operation: " detail
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result KanbanOp app.schema/MessageDecodeError
            :generics Input
            :open :decode
          :tests $ [] $ %{} 'TestEntry (:name |accepts-typed-and-rejects-bad-payloads)
            :code $ quote $ do
              assert=
                Result :ok $ KanbanOp :card/move |b1 |c1 |k2
                decode-kanban-op $ KanbanOp :card/move |b1 |c1 |k2
              assert=
                Result :ok $ KanbanOp :card/shift |b1 |c1 -1
                try-parse-cirru-edn-as
                  format-cirru-edn $ KanbanOp :card/shift |b1 |c1 -1
                  , app.feature.kanban.schema/KanbanOp
              assert= true $ match (decode-kanban-op 42)
                (:err _) true
                _ false
            :tags $ #{} :client :schema :server
        'default-settings $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def default-settings (UserSettings :compact? false :accent |#2a8bd6)
          :examples $ []
          :schema $ quote UserSettings
        'empty-cold-store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def empty-cold-store
            ColdStore :history ({}) :details $ {}
          :examples $ []
          :schema $ quote ColdStore
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.feature.kanban.schema
          :require
            app.schema :refer $ DatabaseDecodeError invalid-message
            cumulo-reel.partition :refer $ struct-tree-input
    'app.feature.kanban.server $ %{} 'FileEntry
      :defs $ {}
        '*cold-store $ %{} 'CodeEntry
          :doc "|Cold history and card details. They are written by committed operations and read only through queries."
          :code $ quote $ defref *cold-store
            if (path-exists? cold-storage-file)
              match
                read-cold-store $ read-file cold-storage-file
                (:ok store) store
                (:err error)
                  do (eprintln "|Invalid cold storage, starting empty:" error) app.feature.kanban.schema/empty-cold-store
              , app.feature.kanban.schema/empty-cold-store
          :examples $ []
          :schema $ quote $ Ref app.feature.kanban.schema/ColdStore
        'after-domain-op! $ %{} 'CodeEntry
          :doc "|Append cold history and card details derived from one committed operation."
          :code $ quote $ defn after-domain-op! (db-before db-after op sid op-id op-time)
            match op
              (:kanban kanban-op)
                swap! *cold-store $ fn (cold)
                  fn-type $ Fn app.feature.kanban.schema/ColdStore $ -> app.feature.kanban.schema/ColdStore
                  apply-cold-effects cold (kanban-effects db-before db-after kanban-op sid op-id op-time) cold-history-limit
              _ &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/Db schema/DomainOp Number String Number (-> Unit) (:features :state)
        'answer-query $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn answer-query (db sid query) (query-reply db @*cold-store sid query)
          :examples $ []
          :schema $ quote $ Fn schema/Db Number schema/Query (-> schema/QueryReply) (:features :state)
        'cold-history-limit $ %{} 'CodeEntry
          :doc "|Per-user bound of the in-process cold history log used by this template."
          :code $ quote $ def cold-history-limit 2000
          :examples $ []
          :schema $ quote Number
        'cold-storage-file $ %{} 'CodeEntry
          :doc "|File holding cold history and card details, separate from the hot database snapshot."
          :code $ quote $ def cold-storage-file
            if (empty? calcit-dirname) |cold-storage.cirru $ str calcit-dirname |/cold-storage.cirru
          :examples $ []
          :schema $ quote String
        'persist-cold! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn persist-cold! ()
            check-write-file! cold-storage-file $ format-cirru-edn @*cold-store
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'project $ %{} 'CodeEntry
          :doc "|Project one partition with the current cold store (only history-rev is read from it)."
          :code $ quote $ defn project (db key) (project-partition db @*cold-store key)
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/PartitionKey (-> schema/PartitionView) (:features :state)
        'query-reply $ %{} 'CodeEntry
          :doc "|Answer one cold read using the session identity; history is always the caller's own."
          :code $ quote $ defn query-reply (db cold sid query)
            match (session-user-id db sid)
              (:none) (app.schema/QueryReply :denied |login-required)
              (:some user-id)
                match query
                  (:history cursor limit)
                    app.schema/QueryReply :history $ history-page cold user-id cursor limit
                  (:card-detail board-id card-id) (card-detail-reply db cold board-id card-id)
          :examples $ []
          :schema $ quote $ Fn schema/Db app.feature.kanban.schema/ColdStore Number schema/Query (-> schema/QueryReply)
          :tests $ [] $ %{} 'TestEntry (:name |identity-comes-from-session)
            :code $ quote $ let
                db $ app.feature.kanban.updater/apply-kanban app.feature.kanban.updater/fixture-db (app.feature.kanban.schema/KanbanOp :board/create |Plan) 1 |b1 1
                cold $ apply-cold-effects app.feature.kanban.schema/empty-cold-store
                  kanban-effects app.feature.kanban.updater/fixture-db db (app.feature.kanban.schema/KanbanOp :board/create |Plan) 1 |b1 1
                  , 100
              assert= (app.schema/QueryReply :denied |login-required)
                query-reply db cold 2 $ app.schema/Query :history None 10
              match
                query-reply db cold 1 $ app.schema/Query :history None 10
                (:history page)
                  assert= 1 $ :history-rev page
                _ $ raise |Expected-history-page
            :tags $ #{} :kanban :server
        'read-cold-store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn read-cold-store (content)
            match (try-parse-cirru-edn-as content app.feature.kanban.schema/ColdStore)
              (:ok store) (Result :ok store)
              (:err detail)
                Result :err $ schema/DatabaseDecodeError :invalid |cold $ str "|Malformed cold Cirru EDN: " detail
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result app.feature.kanban.schema/ColdStore schema/DatabaseDecodeError
          :tests $ [] $ %{} 'TestEntry (:name |rejects-malformed-and-roundtrips)
            :code $ quote $ do
              assert= true $ match (read-cold-store "|{} (:history")
                (:err _) true
                _ false
              assert= (Result :ok app.feature.kanban.schema/empty-cold-store)
                read-cold-store $ format-cirru-edn app.feature.kanban.schema/empty-cold-store
            :tags $ #{} :kanban :server
      :ns $ %{} 'NsEntry
        :doc "|Kanban server-side business state: the cold store, its persistence, cold effects and query answers."
        :code $ quote $ ns app.feature.kanban.server
          :require (app.schema :as schema)
            app.$meta :refer $ calcit-dirname
            calcit.std.fs :refer $ path-exists? check-write-file!
            app.feature.kanban.twig :refer $ project-partition
            app.feature.kanban.updater :refer $ kanban-effects apply-cold-effects history-page card-detail-reply session-user-id
    'app.feature.kanban.twig $ %{} 'FileEntry
      :defs $ {}
        'affected-partitions $ %{} 'CodeEntry
          :doc "|Partitions whose projection may change after one operation, computed from the database before the operation (so log-out still dirties the old user). Only live partitions are re-projected; route changes only alter subscriptions."
          :code $ quote $ defn affected-partitions (db op sid)
            let
                user-keys $ match (app.feature.kanban.updater/session-user-id db sid)
                  (:some user-id)
                    #{} $ PartitionKey :user user-id
                  (:none)
                    assert-type (#{}) (Set PartitionKey)
              match op
                (:kanban kanban-op)
                  let
                      board-key $ fn (board-id)
                        fn-type $ Fn String $ -> (Set PartitionKey)
                        include
                          include user-keys $ PartitionKey :lobby
                          PartitionKey :board board-id
                    match kanban-op
                      (:board/create _title)
                        include user-keys $ PartitionKey :lobby
                      (:board/rename board-id _title) (board-key board-id)
                      (:column/add board-id _title) (board-key board-id)
                      (:card/add board-id _column-id _title) (board-key board-id)
                      (:card/rename board-id _card-id _title) (board-key board-id)
                      (:card/move board-id _card-id _column-id) (board-key board-id)
                      (:card/shift board-id _card-id _step) (board-key board-id)
                      (:card/remove board-id _card-id) (board-key board-id)
                      (:card/edit-detail board-id _card-id _description) (board-key board-id)
                      (:settings/toggle-compact) user-keys
                      (:settings/set-accent _accent) user-keys
                (:router/change _router)
                  assert-type (#{}) (Set PartitionKey)
                (:session/remove-message _message)
                  assert-type (#{}) (Set PartitionKey)
                _ $ include user-keys $ PartitionKey :lobby
          :examples $ []
          :schema $ quote $ Fn app.schema/Db app.schema/DomainOp Number
            -> $ Set PartitionKey
        'project-lobby $ %{} 'CodeEntry
          :doc "|Bounded public lobby: board briefs and online user names. Passwords and per-session data never enter it."
          :code $ quote $ defn project-lobby (db)
            LobbyView :boards
              .filter-map-kv (:boards db)
                fn (id board)
                  fn-type $ Fn String app.feature.kanban.schema/Board $ -> (MapEntryDecision String BoardBrief)
                  MapEntryDecision :keep id $ BoardBrief :id id :title (:title board) :card-count $ .len (:cards board)
              , :online $ .foldl
                map-entries $ :sessions db
                {}
                fn (acc pair)
                  fn-type $ Fn (Map String String) (MapEntry Number app.schema/Session)
                    -> $ Map String String
                  let
                      _sid $ :key pair
                      raw-session $ :value pair
                    let
                        session $ assert-type raw-session app.schema/Session
                      match (:user-id session)
                        (:none) acc
                        (:some user-id)
                          match
                            get (:users db) user-id
                            (:some raw-user)
                              assoc acc user-id $ :name $ assert-type raw-user app.schema/User
                            (:none) acc
          :examples $ []
          :schema $ quote $ Fn app.schema/Db (-> LobbyView)
        'project-partition $ %{} 'CodeEntry
          :doc "|Project one partition from hot state. The user partition only carries history-rev from cold storage, never the events themselves."
          :code $ quote $ defn project-partition (db cold key)
            match key
              (:lobby)
                PartitionView :lobby $ project-lobby db
              (:board board-id)
                match (board-of db board-id)
                  (:some board) (PartitionView :board board)
                  (:none) (PartitionView :missing)
              (:user user-id)
                match
                  get (:users db) user-id
                  (:none) (PartitionView :missing)
                  (:some raw-user)
                    let
                        user $ assert-type raw-user app.schema/User
                      PartitionView :user $ UserHotView :id user-id :name (:name user) :settings
                        match
                          get (:settings db) user-id
                          (:some raw) (assert-type raw app.feature.kanban.schema/UserSettings)
                          (:none) app.feature.kanban.schema/default-settings
                        , :history-rev $ match
                          get (:history cold) user-id
                          (:some events) (.len events)
                          (:none) 0
          :examples $ []
          :schema $ quote $ Fn app.schema/Db app.feature.kanban.schema/ColdStore PartitionKey (-> PartitionView)
        'session-partitions $ %{} 'CodeEntry
          :doc "|Server-side authorization: only signed-in sessions subscribe, only to their own user partition, and to the board they currently route to. Logging out drops every partition."
          :code $ quote $ defn session-partitions (db session)
            match (:user-id session)
              (:none) (#{})
              (:some user-id)
                let
                    router $ :router session
                    base $ #{} (PartitionKey :lobby) (PartitionKey :user user-id)
                  if
                    = :board $ :name router
                    match (:target router)
                      (:some board-id)
                        if
                          .some? $ board-of db board-id
                          include base $ PartitionKey :board board-id
                          , base
                      (:none) base
                    , base
          :examples $ []
          :schema $ quote $ Fn app.schema/Db app.schema/Session
            -> $ Set PartitionKey
          :tests $ [] $ %{} 'TestEntry (:name |authorization-follows-session)
            :code $ quote $ let
                db0 $ struct-with app.feature.kanban.updater/fixture-db $ :users
                  {} $ |u1 $ app.schema/User :id |u1 :name |Ann :nickname None :avatar None :password |hash
                db $ app.feature.kanban.updater/apply-kanban db0 (app.feature.kanban.schema/KanbanOp :board/create |Plan) 1 |b1 1
                session $ fn (sid)
                  fn-type $ Fn Number $ -> app.schema/Session
                  assert-type
                    .unwrap $ get (:sessions db) sid
                    , app.schema/Session
                on-board $ fn (target)
                  fn-type $ Fn String $ -> app.schema/Session
                  struct-with (session 1)
                    :router $ app.schema/Router :name :board :target $ Some target
              assert= (#{})
                session-partitions db $ session 2
              assert=
                #{} (PartitionKey :lobby) (PartitionKey :user |u1)
                session-partitions db $ session 1
              assert=
                #{} (PartitionKey :lobby) (PartitionKey :user |u1) (PartitionKey :board |b1)
                session-partitions db $ on-board |b1
              assert=
                #{} (PartitionKey :lobby) (PartitionKey :user |u1)
                session-partitions db $ on-board |nope
              match
                project-partition db app.feature.kanban.schema/empty-cold-store $ PartitionKey :lobby
                (:lobby lobby)
                  do
                    assert=
                      {} $ |u1 |Ann
                      :online lobby
                    assert= 0 $ :card-count $ .unwrap
                      get (:boards lobby) |b1
                _ $ raise |Expected-lobby
              assert= (PartitionView :missing)
                project-partition db app.feature.kanban.schema/empty-cold-store $ PartitionKey :board |nope
              match
                project-partition db app.feature.kanban.schema/empty-cold-store $ PartitionKey :user |u1
                (:user view)
                  do
                    assert= app.feature.kanban.schema/default-settings $ :settings view
                    assert= 0 $ :history-rev view
                _ $ raise |Expected-user-view
              assert=
                #{} (PartitionKey :lobby) (PartitionKey :user |u1) (PartitionKey :board |b1)
                affected-partitions db
                  app.schema/DomainOp :kanban $ app.feature.kanban.schema/KanbanOp :card/move |b1 |c1 |k1
                  , 1
              assert=
                #{} $ PartitionKey :user |u1
                affected-partitions db
                  app.schema/DomainOp :kanban $ app.feature.kanban.schema/KanbanOp :settings/toggle-compact
                  , 1
              assert= (#{})
                affected-partitions db
                  app.schema/DomainOp :router/change $ app.schema/Router :name :home :target None
                  , 1
            :tags $ #{} :partition :server
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.feature.kanban.twig
          :require
            app.schema :refer $ PartitionKey PartitionView
            app.feature.kanban.updater :refer $ board-of board-cards
            app.feature.kanban.schema :refer $ BoardBrief LobbyView UserHotView
    'app.feature.kanban.updater $ %{} 'FileEntry
      :defs $ {}
        'add-card $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn add-card (board column-id title user-id op-id op-time)
            if
              .some? $ get (:columns board) column-id
              struct-with board $ :cards $ assoc (:cards board) op-id
                Card :id op-id :column-id column-id :rank
                  next-rank $ column-card-ranks board column-id
                  , :title title :detail-rev 0 :updated-at op-time :updated-by user-id
              , board
          :examples $ []
          :schema $ quote $ Fn Board String String String String Number (-> Board)
        'apply-cold-effects $ %{} 'CodeEntry
          :doc "|Append history and replace card details. Per-user history is bounded; trimming shifts cursors, so clients re-read the first page after history-rev changes."
          :code $ quote $ defn apply-cold-effects (cold effects history-limit)
            let
                history $ .foldl (:history effects) (:history cold)
                  fn (acc event)
                    fn-type $ Fn
                      Map String $ List HistoryEvent
                      , HistoryEvent $ ->
                        Map String $ List HistoryEvent
                    let
                        user-id $ :user-id event
                        events $ match (get acc user-id)
                          (:some existing) (conj existing event)
                          (:none) ([] event)
                        size $ .len events
                      assoc acc user-id $ if (> size history-limit)
                        slice events $ - size history-limit
                        , events
                details $ .foldl (:details effects) (:details cold)
                  fn (acc detail)
                    fn-type $ Fn (Map String CardDetail) CardDetail $ -> (Map String CardDetail)
                    assoc acc (:card-id detail) detail
              struct-with cold (:history history) (:details details)
          :examples $ []
          :schema $ quote $ Fn app.feature.kanban.schema/ColdStore ColdEffects Number (-> app.feature.kanban.schema/ColdStore)
        'apply-kanban $ %{} 'CodeEntry
          :doc "|Pure Kanban reducer. Anonymous sessions and invalid targets leave the database unchanged."
          :code $ quote $ defn apply-kanban (db op sid op-id op-time)
            match (session-user-id db sid)
              (:none) db
              (:some user-id)
                match op
                  (:board/create title)
                    if (blank? title) db $ create-board db (trim title) op-id op-time
                  (:board/rename board-id title)
                    if (blank? title) db $ update-board db board-id $ fn (board)
                      struct-with board $ :title $ trim title
                  (:column/add board-id title)
                    if (blank? title) db $ update-board db board-id $ fn (board)
                      struct-with board $ :columns $ assoc (:columns board) op-id
                        Column :id op-id :title (trim title) :rank $ next-rank $ map (board-columns board)
                          fn (column)
                            fn-type $ Fn Column $ -> Number
                            :rank column
                  (:card/add board-id column-id title)
                    if (blank? title) db $ update-board db board-id $ fn (board)
                      add-card board column-id (trim title) user-id op-id op-time
                  (:card/rename board-id card-id title)
                    if (blank? title) db $ update-board db board-id $ fn (board)
                      update-card board card-id $ fn (card)
                        touch-card
                          struct-with card $ :title $ trim title
                          , user-id op-time
                  (:card/move board-id card-id column-id)
                    update-board db board-id $ fn (board) (move-card board card-id column-id user-id op-time)
                  (:card/shift board-id card-id step)
                    update-board db board-id $ fn (board) (shift-card board card-id step)
                  (:card/remove board-id card-id)
                    update-board db board-id $ fn (board)
                      struct-with board $ :cards $ dissoc (:cards board) card-id
                  (:card/edit-detail board-id card-id _description)
                    update-board db board-id $ fn (board)
                      update-card board card-id $ fn (card)
                        touch-card
                          struct-with card $ :detail-rev $ inc (:detail-rev card)
                          , user-id op-time
                  (:settings/toggle-compact)
                    update-settings db user-id $ fn (settings)
                      struct-with settings $ :compact? $ not (:compact? settings)
                  (:settings/set-accent accent)
                    update-settings db user-id $ fn (settings)
                      struct-with settings $ :accent accent
          :examples $ []
          :schema $ quote $ Fn app.schema/Db KanbanOp Number String Number (-> app.schema/Db)
          :tests $ [] $ %{} 'TestEntry (:name |board-card-lifecycle)
            :code $ quote $ let
                db0 fixture-db
                anon $ apply-kanban db0 (KanbanOp :board/create |Nope) 2 |bx 1
                db1 $ apply-kanban db0 (KanbanOp :board/create "| Plan ") 1 |b1 1
                db2 $ apply-kanban db1 (KanbanOp :card/add |b1 |b1-todo |A) 1 |c1 2
                db3 $ apply-kanban db2 (KanbanOp :card/add |b1 |b1-todo |B) 1 |c2 3
                db4 $ apply-kanban db3 (KanbanOp :card/shift |b1 |c2 -1) 1 |o4 4
                db5 $ apply-kanban db4 (KanbanOp :card/move |b1 |c1 |b1-done) 1 |o5 5
                blank $ apply-kanban db5 (KanbanOp :card/add |b1 |b1-todo "|  ") 1 |o6 6
                bad-column $ apply-kanban db5 (KanbanOp :card/move |b1 |c2 |missing) 1 |o7 7
                card-in $ fn (db card-id)
                  fn-type $ Fn app.schema/Db String $ -> Card
                  match (board-of db |b1)
                    (:some board)
                      assert-type
                        .unwrap $ get (:cards board) card-id
                        , Card
                    (:none) (raise |Missing-board)
              assert= db0 anon
              assert= |Plan $ :title $ .unwrap (board-of db1 |b1)
              assert= 3 $ .len $ :columns
                .unwrap $ board-of db1 |b1
              assert= 1 $ :rank $ card-in db2 |c1
              assert= 2 $ :rank $ card-in db3 |c2
              assert= 2 $ :rank $ card-in db4 |c1
              assert= 1 $ :rank $ card-in db4 |c2
              assert= |b1-done $ :column-id $ card-in db5 |c1
              assert= 1 $ :rank $ card-in db5 |c1
              assert= |u1 $ :updated-by $ card-in db5 |c1
              assert= db5 blank
              assert= db5 bad-column
            :tags $ #{} :kanban :server
        'board-cards $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn board-cards (board)
            map-list-kv (:cards board)
              fn (_id value)
                fn-type $ Fn String Card $ -> Card
                , value
          :examples $ []
          :schema $ quote $ Fn Board
            -> $ List Card
        'board-columns $ %{} 'CodeEntry (:doc "|Columns ordered by rank.")
          :code $ quote $ defn board-columns (board)
            .sort-by
              map-list-kv (:columns board)
                fn (_id value)
                  fn-type $ Fn String Column $ -> Column
                  , value
              fn (column)
                fn-type $ Fn Column $ -> Number
                :rank column
          :examples $ []
          :schema $ quote $ Fn Board
            -> $ List Column
        'board-of $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn board-of (db board-id)
            match
              get (:boards db) board-id
              (:some raw)
                Some $ assert-type raw Board
              (:none) None
          :examples $ []
          :schema $ quote $ Fn app.schema/Db String
            -> $ Option Board
        'card-column $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn card-column (board-option card-id)
            match board-option
              (:some board)
                match
                  get (:cards board) card-id
                  (:some raw)
                    :column-id $ assert-type raw Card
                  (:none) |
              (:none) |
          :examples $ []
          :schema $ quote $ Fn (Option Board) String (-> String)
        'card-detail-reply $ %{} 'CodeEntry
          :doc "|Read cold card content only while the hot card exists; the returned rev lets clients drop stale responses."
          :code $ quote $ defn card-detail-reply (db cold board-id card-id)
            match (board-of db board-id)
              (:none) (app.schema/QueryReply :missing board-id)
              (:some board)
                match
                  get (:cards board) card-id
                  (:none) (app.schema/QueryReply :missing card-id)
                  (:some _)
                    app.schema/QueryReply :card-detail $ match
                      get (:details cold) card-id
                      (:some raw) (assert-type raw CardDetail)
                      (:none)
                        CardDetail :card-id card-id :board-id board-id :rev 0 :description | :updated-at 0
          :examples $ []
          :schema $ quote $ Fn app.schema/Db app.feature.kanban.schema/ColdStore String String (-> app.schema/QueryReply)
        'card-title $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn card-title (board-option card-id)
            match board-option
              (:some board)
                match
                  get (:cards board) card-id
                  (:some raw)
                    :title $ assert-type raw Card
                  (:none) card-id
              (:none) card-id
          :examples $ []
          :schema $ quote $ Fn (Option Board) String (-> String)
        'column-card-ranks $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn column-card-ranks (board column-id)
            map (column-cards board column-id)
              fn (card)
                fn-type $ Fn Card $ -> Number
                :rank card
          :examples $ []
          :schema $ quote $ Fn Board String
            -> $ List Number
        'column-cards $ %{} 'CodeEntry (:doc "|Cards of one column ordered by rank.")
          :code $ quote $ defn column-cards (board column-id)
            -> (board-cards board)
              filter $ fn (card)
                fn-type $ Fn Card $ -> Bool
                = column-id $ :column-id card
              .sort-by $ fn (card)
                fn-type $ Fn Card $ -> Number
                :rank card
          :examples $ []
          :schema $ quote $ Fn Board String
            -> $ List Card
        'column-title $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn column-title (board-option column-id)
            match board-option
              (:some board)
                match
                  get (:columns board) column-id
                  (:some raw)
                    :title $ assert-type raw Column
                  (:none) column-id
              (:none) column-id
          :examples $ []
          :schema $ quote $ Fn (Option Board) String (-> String)
        'create-board $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn create-board (db title op-id op-time)
            let
                column $ fn (suffix label rank)
                  fn-type $ Fn String String Number $ -> Column
                  let
                      id $ str op-id |- suffix
                    Column :id id :title label :rank rank
                columns $ {}
                    str op-id |-todo
                    column |todo |Todo 1
                  (str op-id |-doing) (column |doing |Doing 2)
                  (str op-id |-done) (column |done |Done 3)
              struct-with db $ :boards $ assoc (:boards db) op-id
                Board :id op-id :title title :created-at op-time :columns columns :cards $ {}
          :examples $ []
          :schema $ quote $ Fn app.schema/Db String String Number (-> app.schema/Db)
        'fixture-db $ %{} 'CodeEntry
          :doc "|Deterministic database with one signed-in session (1) and one anonymous session (2) for reducer tests."
          :code $ quote $ def fixture-db
            app.schema/Db :sessions
              {}
                1 $ app.schema/Session :id 1 :user-id (Some |u1) :nickname None :router app.schema/router :messages $ {}
                2 $ app.schema/Session :id 2 :user-id None :nickname None :router app.schema/router :messages $ {}
              , :users ({}) :boards ({}) :settings $ {}
          :examples $ []
          :schema $ quote app.schema/Db
        'history-page $ %{} 'CodeEntry
          :doc "|Newest-first page ending before an exclusive cursor into the append-only log; page size is clamped to 1..50."
          :code $ quote $ defn history-page (cold user-id cursor limit)
            let
                events $ match
                  get (:history cold) user-id
                  (:some existing) existing
                  (:none)
                    assert-type ([]) (List HistoryEvent)
                total $ .len events
                page-size $ if (< limit 1) 1 $ if (> limit 50) 50 limit
                end $ match cursor
                  (:some position)
                    if (< position 0) 0 $ if (> position total) total position
                  (:none) total
                start $ if (> end page-size) (- end page-size) 0
              app.feature.kanban.schema/HistoryPage :items
                reverse $ slice events start $ Some end
                , :next-cursor
                  if (> start 0) (Some start) None
                  , :history-rev total
          :examples $ []
          :schema $ quote $ Fn app.feature.kanban.schema/ColdStore String (Option Number) Number (-> app.feature.kanban.schema/HistoryPage)
          :tests $ [] $ %{} 'TestEntry (:name |stable-cursor-paging-and-bound)
            :code $ quote $ let
                event $ fn (id)
                  fn-type $ Fn String $ -> HistoryEvent
                  HistoryEvent :id id :time 0 :user-id |u1 :kind :card/add :board-id |b1 :summary id
                effects $ ColdEffects :history
                  map ([] |e1 |e2 |e3 |e4) event
                  , :details $ []
                cold $ apply-cold-effects app.feature.kanban.schema/empty-cold-store effects 3
                first-page $ history-page cold |u1 None 2
                second-page $ history-page cold |u1 (:next-cursor first-page) 2
                ids $ fn (page)
                  fn-type $ Fn app.feature.kanban.schema/HistoryPage $ -> (List String)
                  map (:items page)
                    fn (item)
                      fn-type $ Fn HistoryEvent $ -> String
                      :id item
              assert= 3 $ :history-rev first-page
              assert= ([] |e4 |e3) (ids first-page)
              assert= (Some 1) (:next-cursor first-page)
              assert= ([] |e2) (ids second-page)
              assert= None $ :next-cursor second-page
              assert= ([])
                :items $ history-page cold |nobody None 10
            :tags $ #{} :kanban :server
        'kanban-effects $ %{} 'CodeEntry
          :doc "|Derive cold writes from a committed operation by comparing the touched board before and after; rejected or no-op operations produce no history."
          :code $ quote $ defn kanban-effects (db-before db-after op sid op-id op-time)
            let
                none $ ColdEffects :history ([]) :details $ []
                event $ fn (user-id kind board-id summary)
                  fn-type $ Fn String Tag String String $ -> HistoryEvent
                  HistoryEvent :id op-id :time op-time :user-id user-id :kind kind :board-id board-id :summary summary
                board-change $ fn (board-id)
                  fn-type $ Fn String $ ->
                    Option $ List Board
                  let
                      before $ board-of db-before board-id
                      after $ board-of db-after board-id
                    if (= before after) None $ Some $ []
                only $ fn (user-id kind board-id summary)
                  fn-type $ Fn String Tag String String $ -> ColdEffects
                  match (board-change board-id)
                    (:none) none
                    (:some _)
                      ColdEffects :history
                        [] $ event user-id kind board-id summary
                        , :details $ []
              match (session-user-id db-before sid)
                (:none) none
                (:some user-id)
                  let
                      before-of $ fn (board-id)
                        fn-type $ Fn String $ -> (Option Board)
                        board-of db-before board-id
                      after-of $ fn (board-id)
                        fn-type $ Fn String $ -> (Option Board)
                        board-of db-after board-id
                    match op
                      (:board/create title)
                        only user-id :board/create op-id $ str "|created board " title
                      (:board/rename board-id title)
                        only user-id :board/rename board-id $ str "|renamed board to " title
                      (:column/add board-id title)
                        only user-id :column/add board-id $ str "|added column " title
                      (:card/add board-id column-id title)
                        only user-id :card/add board-id $ str "|added card " title "| to " $ column-title (after-of board-id) column-id
                      (:card/rename board-id card-id title)
                        only user-id :card/rename board-id $ str "|renamed card "
                          card-title (before-of board-id) card-id
                          , "| to " title
                      (:card/move board-id card-id column-id)
                        only user-id :card/move board-id $ str "|moved "
                          card-title (before-of board-id) card-id
                          , "| from "
                            column-title (before-of board-id)
                              card-column (before-of board-id) card-id
                            , "| to " $ column-title (after-of board-id) column-id
                      (:card/shift board-id card-id _step)
                        only user-id :card/shift board-id $ str "|reordered " $ card-title (before-of board-id) card-id
                      (:card/remove board-id card-id)
                        only user-id :card/remove board-id $ str "|removed card " $ card-title (before-of board-id) card-id
                      (:card/edit-detail board-id card-id description)
                        match (after-of board-id)
                          (:none) none
                          (:some board)
                            match
                              get (:cards board) card-id
                              (:none) none
                              (:some raw-card)
                                let
                                    card $ assert-type raw-card Card
                                  ColdEffects :history
                                    [] $ event user-id :card/edit-detail board-id $ str "|edited description of " (:title card)
                                    , :details $ [] $ CardDetail :card-id card-id :board-id board-id :rev (:detail-rev card) :description description :updated-at op-time
                      (:settings/toggle-compact) none
                      (:settings/set-accent _accent) none
          :examples $ []
          :schema $ quote $ Fn app.schema/Db app.schema/Db KanbanOp Number String Number (-> ColdEffects)
          :tests $ [] $ %{} 'TestEntry (:name |history-and-versioned-detail)
            :code $ quote $ let
                db1 $ apply-kanban fixture-db (KanbanOp :board/create |Plan) 1 |b1 1
                db2 $ apply-kanban db1 (KanbanOp :card/add |b1 |b1-todo |A) 1 |c1 2
                move-op $ KanbanOp :card/move |b1 |c1 |b1-done
                db3 $ apply-kanban db2 move-op 1 |o3 3
                move-effects $ kanban-effects db2 db3 move-op 1 |o3 3
                noop-op $ KanbanOp :card/move |b1 |c1 |missing
                noop-effects $ kanban-effects db3 (apply-kanban db3 noop-op 1 |o4 4) noop-op 1 |o4 4
                edit-op $ KanbanOp :card/edit-detail |b1 |c1 "|Write the spec"
                db4 $ apply-kanban db3 edit-op 1 |o5 5
                edit-effects $ kanban-effects db3 db4 edit-op 1 |o5 5
                cold $ apply-cold-effects (apply-cold-effects app.feature.kanban.schema/empty-cold-store move-effects 100) edit-effects 100
              assert= "|moved A from Todo to Done" $ :summary $ .unwrap
                first $ :history move-effects
              assert= ([]) (:history noop-effects)
              assert= 1 $ :detail-rev $ assert-type
                .unwrap $ get
                  :cards $ .unwrap $ board-of db4 |b1
                  , |c1
                , Card
              assert= 1 $ :rev $ .unwrap
                first $ :details edit-effects
              assert= 2 $ .len $ .unwrap
                get (:history cold) |u1
              match (card-detail-reply db4 cold |b1 |c1)
                (:card-detail detail)
                  do
                    assert= 1 $ :rev detail
                    assert= "|Write the spec" $ :description detail
                _ $ raise |Expected-card-detail
              assert= (app.schema/QueryReply :missing |c9) (card-detail-reply db4 cold |b1 |c9)
              match (card-detail-reply db2 app.feature.kanban.schema/empty-cold-store |b1 |c1)
                (:card-detail detail)
                  assert= 0 $ :rev detail
                _ $ raise |Expected-empty-detail
            :tags $ #{} :kanban :server
        'move-card $ %{} 'CodeEntry
          :doc "|Move a card to the end of another column by changing two leaves: column-id and rank."
          :code $ quote $ defn move-card (board card-id column-id user-id op-time)
            if
              .some? $ get (:columns board) column-id
              update-card board card-id $ fn (card)
                if
                  = column-id $ :column-id card
                  , card $ struct-with card (:column-id column-id)
                    :rank $ next-rank $ column-card-ranks board column-id
                    :updated-at op-time
                    :updated-by user-id
              , board
          :examples $ []
          :schema $ quote $ Fn Board String String String Number (-> Board)
        'next-rank $ %{} 'CodeEntry
          :doc "|Rank after the current maximum; appending never rewrites sibling ranks."
          :code $ quote $ defn next-rank (ranks)
            inc $ .foldl ranks 0 $ fn (acc rank)
              fn-type $ Fn Number Number $ -> Number
              if (> rank acc) rank acc
          :examples $ []
          :schema $ quote $ Fn (List Number) (-> Number)
        'session-user-id $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn session-user-id (db sid)
            match
              get (:sessions db) sid
              (:some raw-session)
                :user-id $ assert-type raw-session app.schema/Session
              (:none) None
          :examples $ []
          :schema $ quote $ Fn app.schema/Db Number
            -> $ Option String
        'shift-card $ %{} 'CodeEntry
          :doc "|Swap ranks with the neighbor above or below inside the same column; only two rank leaves change."
          :code $ quote $ defn shift-card (board card-id step)
            match
              get (:cards board) card-id
              (:none) board
              (:some raw-card)
                let
                    card $ assert-type raw-card Card
                    siblings $ column-cards board $ :column-id card
                  match
                    find-index siblings $ fn (item)
                      fn-type $ Fn Card $ -> Bool
                      = card-id $ :id item
                    (:none) board
                    (:some index)
                      match
                        nth siblings $ + index $ if (< step 0) -1 1
                        (:none) board
                        (:some neighbor)
                          struct-with board $ :cards $ -> (:cards board)
                            assoc card-id $ struct-with card $ :rank (:rank neighbor)
                            assoc (:id neighbor)
                              struct-with neighbor $ :rank $ :rank card
          :examples $ []
          :schema $ quote $ Fn Board String Number (-> Board)
        'touch-card $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn touch-card (card user-id op-time)
            struct-with card (:updated-at op-time) (:updated-by user-id)
          :examples $ []
          :schema $ quote $ Fn Card String Number (-> Card)
        'update-board $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn update-board (db board-id f)
            match
              get (:boards db) board-id
              (:some raw-board)
                struct-with db $ :boards $ assoc (:boards db) board-id
                  f $ assert-type raw-board Board
              (:none) db
          :examples $ []
          :schema $ quote $ Fn app.schema/Db String
            Fn Board $ -> Board
            -> app.schema/Db
        'update-card $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn update-card (board card-id f)
            match
              get (:cards board) card-id
              (:some raw-card)
                struct-with board $ :cards $ assoc (:cards board) card-id
                  f $ assert-type raw-card Card
              (:none) board
          :examples $ []
          :schema $ quote $ Fn Board String
            Fn Card $ -> Card
            -> Board
        'update-settings $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn update-settings (db user-id f)
            let
                current $ match
                  get (:settings db) user-id
                  (:some raw) (assert-type raw app.feature.kanban.schema/UserSettings)
                  (:none) app.feature.kanban.schema/default-settings
              struct-with db $ :settings $ assoc (:settings db) user-id (f current)
          :examples $ []
          :schema $ quote $ Fn app.schema/Db String
            Fn app.feature.kanban.schema/UserSettings $ -> app.feature.kanban.schema/UserSettings
            -> app.schema/Db
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.feature.kanban.updater
          :require $ app.feature.kanban.schema :refer $ Board Card CardDetail ColdEffects Column HistoryEvent KanbanOp
    'app.feature.kanban.workload $ %{} 'FileEntry
      :defs $ {}
        'ViewFixtureValue $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion ViewFixtureValue (Option app.schema/PartitionView) app.feature.kanban.resource/Resources
          :examples $ []
          :schema $ quote UnionDef
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () (view-fixture) &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit)
        'view-fixture $ %{} 'CodeEntry
          :doc "|Board, missing-board, open-detail resources, user view and empty resources for SSR checks of the Kanban views."
          :code $ quote $ defn view-fixture ()
            let
                db1 $ kanban/apply-kanban kanban/fixture-db (app.feature.kanban.schema/KanbanOp :board/create |Roadmap) 1 |b1 1
                db2 $ kanban/apply-kanban db1 (app.feature.kanban.schema/KanbanOp :card/add |b1 |b1-todo |Ship-partitions) 1 |c1 2
                board $ .unwrap $ kanban/board-of db2 |b1
                request $ resource/begin-detail-query resource/empty-resources |b1 |c1
                resources $ resource/receive-reply (:resources request) (:request-id request)
                  app.schema/QueryReply :card-detail $ app.feature.kanban.schema/CardDetail :card-id |c1 :board-id |b1 :rev 0 :description |Cold-text :updated-at 0
                user-view $ schema/PartitionView :user $ app.feature.kanban.schema/UserHotView :id |u1 :name |Ann :settings app.feature.kanban.schema/default-settings :history-rev 3
              []
                Some $ schema/PartitionView :board board
                Some $ schema/PartitionView :missing
                , resources (Some user-view) resource/empty-resources
          :examples $ []
          :schema $ quote $ Fn
            -> $ List ViewFixtureValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.feature.kanban.workload
          :require (app.schema :as schema) (app.feature.kanban.updater :as kanban) (app.feature.kanban.resource :as resource)
    'app.hooks.client $ %{} 'FileEntry
      :defs $ {}
        'after-partition-update! $ %{} 'CodeEntry
          :doc "|Called after a partition snapshot or patch is published, e.g. to refetch stale cold content."
          :code $ quote $ defn after-partition-update! (key partitions) (kanban-client/refresh-stale-details! key partitions)
          :examples $ []
          :schema $ quote $ Fn app.schema/PartitionKey
            Map app.schema/PartitionKey $ cumulo-reel.partition/PartitionSlot app.schema/PartitionView
            -> Unit
            :features :state
        'class-mapper $ %{} 'CodeEntry
          :doc "|Feature structs and enums that ws-edn must restore by name inside partition views and query replies."
          :code $ quote $ def class-mapper
            {}
              :LobbyView $ any:box $ kanban-schema/LobbyView :boards ({}) :online ({})
              :BoardBrief $ any:box $ kanban-schema/BoardBrief :id | :title | :card-count 0
              :Board $ any:box $ kanban-schema/Board :id | :title | :created-at 0 :columns ({}) :cards ({})
              :Column $ any:box $ kanban-schema/Column :id | :title | :rank 0
              :Card $ any:box $ kanban-schema/Card :id | :column-id | :rank 0 :title | :detail-rev 0 :updated-at 0 :updated-by |
              :UserHotView $ any:box $ kanban-schema/UserHotView :id | :name | :settings kanban-schema/default-settings :history-rev 0
              :UserSettings $ any:box kanban-schema/default-settings
              :QueryReply $ any:box $ app.schema/QueryReply :missing |
              :HistoryPage $ any:box $ kanban-schema/HistoryPage :items ([]) :next-cursor None :history-rev 0
              :HistoryEvent $ any:box $ kanban-schema/HistoryEvent :id | :time 0 :user-id | :kind :init :board-id | :summary |
              :CardDetail $ any:box $ kanban-schema/CardDetail :card-id | :board-id | :rev 0 :description | :updated-at 0
          :examples $ []
          :schema $ quote $ Map Tag Any
        'dispatch-client! $ %{} 'CodeEntry
          :doc "|Handle feature client-local operations; return false to send the operation to the server."
          :code $ quote $ defn dispatch-client! (op) (kanban-client/dispatch-client! op)
          :examples $ []
          :schema $ quote $ Fn app.schema/Op (-> Bool) (:features :state)
        'on-partition-drop! $ %{} 'CodeEntry
          :doc "|Called when the server revokes a partition; clear private caches tied to it."
          :code $ quote $ defn on-partition-drop! (key) (kanban-client/on-partition-drop! key)
          :examples $ []
          :schema $ quote $ Fn app.schema/PartitionKey (-> Unit) (:features :state)
        'on-query-reply! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-query-reply! (request-id reply) (kanban-client/receive-reply! request-id reply)
          :examples $ []
          :schema $ quote $ Fn String app.schema/QueryReply (-> Unit) (:features :state)
      :ns $ %{} 'NsEntry
        :doc "|Wiring layer for the browser entry: every call from app.sync.client into business code goes through these functions. Replace their bodies when swapping app.feature.*."
        :code $ quote $ ns app.hooks.client
          :require (app.feature.kanban.client :as kanban-client) (app.feature.kanban.schema :as kanban-schema)
    'app.hooks.server $ %{} 'FileEntry
      :defs $ {}
        'affected-partitions $ %{} 'CodeEntry
          :doc "|Partitions an operation may change, computed from the database before the operation."
          :code $ quote $ defn affected-partitions (db op sid) (kanban-twig/affected-partitions db op sid)
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/DomainOp Number
            -> $ Set schema/PartitionKey
          :tests $ [] $ %{} 'TestEntry (:name |one-diff-for-many-subscribers)
            :code $ quote $ let
                saved-partitions @app.sync.server/*partitions
                saved-progress @app.sync.server/*partition-progress
                saved-dirty @app.sync.server/*dirty-partitions
                saved-metrics @app.sync.server/*partition-metrics
                saved-clients @app.sync.server/*client-states
                saved-cold @app.feature.kanban.server/*cold-store
                saved-payloads @app.sync.server/*partition-payloads
                sids $ [] 1 2 3 4 5
                user $ fn (sid)
                  fn-type $ Fn Number $ -> schema/User
                  schema/User :id (str |u sid) :name (str |user sid) :nickname None :avatar None :password |hash
                session $ fn (sid)
                  fn-type $ Fn Number $ -> schema/Session
                  schema/Session :id sid :user-id
                    Some $ str |u sid
                    , :nickname None :router
                      schema/Router :name :board :target $ Some |b1
                      , :messages $ {}
                sessions-map $ foldl sids
                  assert-type ({}) (Map Number schema/Session)
                  fn (acc sid)
                    fn-type $ Fn (Map Number schema/Session) Number $ -> (Map Number schema/Session)
                    .assoc acc sid $ session sid
                users-map $ foldl sids
                  assert-type ({}) (Map String schema/User)
                  fn (acc sid)
                    fn-type $ Fn (Map String schema/User) Number $ -> (Map String schema/User)
                    .assoc acc (str |u sid) (user sid)
                base $ schema/Db :sessions sessions-map :users users-map :boards ({}) :settings $ {}
                db1 $ app.feature.kanban.updater/apply-kanban base (app.feature.kanban.schema/KanbanOp :board/create |Plan) 1 |b1 1
                add-op $ schema/DomainOp :kanban $ app.feature.kanban.schema/KanbanOp :card/add |b1 |b1-todo |Ship
                db2 $ app.feature.kanban.updater/apply-kanban db1 (app.feature.kanban.schema/KanbanOp :card/add |b1 |b1-todo |Ship) 1 |c1 2
                *sent $ ref $ assert-type ([])
                  List $ cumulo-reel.partition/PartitionAction schema/PartitionKey recollect.edn-diff/TwigVal
                record! $ fn (sid action)
                  fn-type $ Fn Number (cumulo-reel.partition/PartitionAction schema/PartitionKey recollect.edn-diff/TwigVal) (-> Unit) (:features :io :state)
                  swap! *sent conj action
                  match action
                    (:snapshot state)
                      do
                        app.sync.server/handle-partition-send! sid state $ wss.core/WssSendOutcome :accepted
                        app.sync.server/ack-partition-progress-for! sid state
                    (:deltas state _deltas)
                      do
                        app.sync.server/handle-partition-send! sid state $ wss.core/WssSendOutcome :accepted
                        app.sync.server/ack-partition-progress-for! sid state
                    _ &unit
              reset! app.sync.server/*partitions $ assert-type ({})
                Map schema/PartitionKey $ cumulo-reel.partition/PartitionState schema/PartitionKey recollect.edn-diff/TwigVal
              reset! app.sync.server/*partition-progress $ assert-type ({})
                Map Number $ Map schema/PartitionKey cumulo-reel.partition/PartitionProgress
              reset! app.sync.server/*dirty-partitions $ assert-type (#{}) (Set schema/PartitionKey)
              reset! app.sync.server/*partition-metrics app.sync.server/empty-partition-metrics
              reset! app.sync.server/*client-states $ foldl sids
                assert-type ({}) (Map Number app.sync.server/ClientSyncState)
                fn (acc sid)
                  fn-type $ Fn (Map Number app.sync.server/ClientSyncState) Number $ -> (Map Number app.sync.server/ClientSyncState)
                  .assoc acc sid $ struct-with app.sync.server/default-client-sync-state $ :status :active
              reset! app.sync.server/*partition-payloads $ assert-type ({}) (Map schema/PartitionKey app.sync.server/CachedPayload)
              app.sync.server/sync-partitions-with! db1 record!
              reset! app.sync.server/*partition-metrics app.sync.server/empty-partition-metrics
              reset! *sent $ assert-type ([])
                List $ cumulo-reel.partition/PartitionAction schema/PartitionKey recollect.edn-diff/TwigVal
              each (affected-partitions db2 add-op 1)
                fn (key)
                  fn-type $ Fn schema/PartitionKey $ -> Unit
                  swap! app.sync.server/*dirty-partitions include key
                  , &unit
              app.sync.server/sync-partitions-with! db2 record!
              let
                  metrics @app.sync.server/*partition-metrics
                  sent @*sent
                reset! app.sync.server/*partitions saved-partitions
                reset! app.sync.server/*partition-progress saved-progress
                reset! app.sync.server/*dirty-partitions saved-dirty
                reset! app.sync.server/*partition-metrics saved-metrics
                reset! app.sync.server/*client-states saved-clients
                reset! app.feature.kanban.server/*cold-store saved-cold
                reset! app.sync.server/*partition-payloads saved-payloads
                assert= 3 $ :diffs metrics
                assert= true $ >= (.len sent) 5
            :tags $ #{} :partition :server
        'after-domain-op! $ %{} 'CodeEntry
          :doc "|Side effects after a committed operation, such as appending cold data, before partitions are published."
          :code $ quote $ defn after-domain-op! (db-before db-after op sid op-id op-time) (kanban-server/after-domain-op! db-before db-after op sid op-id op-time)
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/Db schema/DomainOp Number String Number (-> Unit) (:features :state)
        'answer-query $ %{} 'CodeEntry
          :doc "|Answer one cold read. Identity must come from the session, never from query parameters."
          :code $ quote $ defn answer-query (db sid query) (kanban-server/answer-query db sid query)
          :examples $ []
          :schema $ quote $ Fn schema/Db Number schema/Query (-> schema/QueryReply) (:features :state)
        'persist! $ %{} 'CodeEntry
          :doc "|Persist feature-owned state next to the hot database snapshot."
          :code $ quote $ defn persist! () (kanban-server/persist-cold!)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'project-partition $ %{} 'CodeEntry
          :doc "|Project one partition. A partition is a visibility boundary: include only data every subscriber may see."
          :code $ quote $ defn project-partition (db key) (kanban-server/project db key)
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/PartitionKey (-> schema/PartitionView) (:features :state)
        'session-partitions $ %{} 'CodeEntry
          :doc "|Server-side authorization: the partitions this session may subscribe to."
          :code $ quote $ defn session-partitions (db session) (kanban-twig/session-partitions db session)
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/Session
            -> $ Set schema/PartitionKey
        'session-store $ %{} 'CodeEntry
          :doc "|Per-connection session Store (route, session messages, login state)."
          :code $ quote $ defn session-store (db session shared) (twig-container db session shared)
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/Session schema/SharedTwig (-> schema/Store)
        'shared-twig $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn shared-twig (db record-count) (twig-shared db record-count)
          :examples $ []
          :schema $ quote $ Fn schema/Db Number (-> schema/SharedTwig)
        'updater $ %{} 'CodeEntry (:doc "|Pure domain reducer used by the Reel.")
          :code $ quote $ defn updater (db op sid op-id op-time) (domain/updater db op sid op-id op-time)
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/DomainOp Number String Number (-> schema/Db)
      :ns $ %{} 'NsEntry
        :doc "|Wiring layer for the server entry: every call from app.sync.server into business code goes through these functions. Replace their bodies when swapping app.feature.*."
        :code $ quote $ ns app.hooks.server
          :require (app.schema :as schema) (app.updater :as domain)
            app.twig.container :refer $ twig-container twig-shared
            app.feature.kanban.twig :as kanban-twig
            app.feature.kanban.server :as kanban-server
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'AttachedView $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct AttachedView (:type Tag) (:content String)
          :examples $ []
          :schema $ quote StructDef
        'ClientMessage $ %{} 'CodeEntry
          :doc "|Typed messages accepted from a browser connection. part/ack names partition, epoch and revision; part/resync asks for a fresh partition snapshot."
          :code $ quote $ defenum ClientMessage (:sync/active Number) (:sync/heartbeat Number) (:sync/idle Number) (:sync/resume Number) (:sync/ack Number) (:dispatch app.schema/Op) (:part/ack app.schema/PartitionKey Number Number) (:part/resync app.schema/PartitionKey) (:query String app.schema/Query)
          :examples $ []
          :schema $ quote EnumDef
        'DatabaseDecodeError $ %{} 'CodeEntry
          :doc "|A path-aware failure produced while decoding untrusted or legacy persisted database data."
          :code $ quote $ defenum DatabaseDecodeError (:invalid String String)
          :examples $ []
          :schema $ quote EnumDef
        'Db $ %{} 'CodeEntry
          :doc "|The nominal hot application database used by reducers and partition projections. Cold history and card details live outside it."
          :code $ quote $ defstruct Db
            :sessions $ Map Number app.schema/Session
            :users $ Map String app.schema/User
            :boards $ Map String app.feature.kanban.schema/Board
            :settings $ Map String app.feature.kanban.schema/UserSettings
          :examples $ []
          :schema $ quote StructDef
        'DomainOp $ %{} 'CodeEntry
          :doc "|Pure business operations accepted by the database reducer; local and server effects stay outside this enum."
          :code $ quote $ defenum DomainOp (:session/connect) (:session/disconnect) (:session/remove-message app.schema/RemoveMessage) (:user/log-in String String) (:user/sign-up String String) (:user/log-out) (:router/change app.schema/Router) (:kanban app.feature.kanban.schema/KanbanOp)
          :examples $ []
          :schema $ quote EnumDef
        'Message $ %{} 'CodeEntry (:doc "|A persisted session message.")
          :code $ quote $ defstruct Message (:id String) (:text String)
          :examples $ []
          :schema $ quote StructDef
        'MessageDecodeError $ %{} 'CodeEntry
          :doc "|Why an untrusted WebSocket value could not become a typed message envelope."
          :code $ quote $ defenum MessageDecodeError (:invalid String)
          :examples $ []
          :schema $ quote EnumDef
        'MessageView $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct MessageView (:id String) (:text String)
          :examples $ []
          :schema $ quote StructDef
        'Op $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum Op (:session/connect) (:session/disconnect) (:session/remove-message app.schema/RemoveMessage) (:user/log-in String String) (:user/sign-up String String) (:user/log-out) (:router/change app.schema/Router) (:effect/persist) (:effect/ping) (:effect/pong) (:effect/connect) (:reel/reset) (:reel/merge) (:kanban app.feature.kanban.schema/KanbanOp) (:client/open-card String String) (:client/close-card String) (:client/load-history Bool)
            :states (List app.schema/StateKey) app.schema/UiStateValue
          :examples $ []
          :schema $ quote EnumDef
        'PartitionKey $ %{} 'CodeEntry
          :doc "|Identity of one synchronization partition. A partition is a visibility boundary: everything inside is visible to all its subscribers."
          :code $ quote $ defenum PartitionKey (:lobby) (:board String) (:user String)
          :examples $ []
          :schema $ quote EnumDef
        'PartitionView $ %{} 'CodeEntry
          :doc "|Typed projection of one partition; :missing marks a deleted or unknown target."
          :code $ quote $ defenum PartitionView (:lobby app.feature.kanban.schema/LobbyView) (:board app.feature.kanban.schema/Board) (:user app.feature.kanban.schema/UserHotView) (:missing)
          :examples $ []
          :schema $ quote EnumDef
        'Query $ %{} 'CodeEntry
          :doc "|Cold read requests. Identity always comes from the server session, never from query parameters."
          :code $ quote $ defenum Query
            :history (Option Number) Number
            :card-detail String String
          :examples $ []
          :schema $ quote EnumDef
        'QueryReply $ %{} 'CodeEntry
          :doc "|Typed cold read results, distinguishing missing content from denied access."
          :code $ quote $ defenum QueryReply (:history app.feature.kanban.schema/HistoryPage) (:card-detail app.feature.kanban.schema/CardDetail) (:missing String) (:denied String)
          :examples $ []
          :schema $ quote EnumDef
        'RemoveMessage $ %{} 'CodeEntry
          :doc "|Concrete payload for removing one session message."
          :code $ quote $ defstruct RemoveMessage (:id String)
          :examples $ []
          :schema $ quote StructDef
        'Router $ %{} 'CodeEntry
          :doc "|The domain route stored for one session; target names the routed entity such as a board id."
          :code $ quote $ defstruct Router (:name Tag)
            :target $ Option String
          :examples $ []
          :schema $ quote StructDef
        'RouterView $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct RouterView (:name Tag)
            :target $ Option String
            :data $ Option $ Map Number (Option String)
            :router $ Option app.schema/RouterView
          :examples $ []
          :schema $ quote StructDef
        'ServerMessage $ %{} 'CodeEntry
          :doc "|Typed synchronization and effect messages sent to a browser. part/* messages carry partition epoch and revisions; query/reply answers one cold read by request id."
          :code $ quote $ defenum ServerMessage (:snapshot Number app.schema/Store)
            :patch Number Number $ List recollect.edn-diff/TwigChange
            :effect/pong
            :part/snapshot app.schema/PartitionKey Number Number app.schema/PartitionView
            :part/patch app.schema/PartitionKey Number $ List cumulo-reel.partition/PartitionDelta
            :part/drop app.schema/PartitionKey
            :query/reply String app.schema/QueryReply
          :examples $ []
          :schema $ quote EnumDef
        'Session $ %{} 'CodeEntry (:doc "|A connected session in the nominal database.")
          :code $ quote $ defstruct Session
            :user-id $ Option String
            :id Number
            :nickname $ Option String
            :router app.schema/Router
            :messages $ Map String app.schema/Message
          :examples $ []
          :schema $ quote StructDef
        'SessionView $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct SessionView
            :user-id $ Option String
            :id $ Option Number
            :nickname $ Option String
            :router app.schema/RouterView
            :messages $ :: 'Map 'String $ quote app.schema/MessageView
          :examples $ []
          :schema $ quote StructDef
        'SharedTwig $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct SharedTwig (:reel-length Number) (:attached app.schema/AttachedView)
            :pages $ Option $ Map Number (Option String)
            :members $ Map Number $ Option String
            :session-count Number
          :examples $ []
          :schema $ quote StructDef
        'StateKey $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion StateKey Tag String Number
          :examples $ []
          :schema $ quote UnionDef
        'Store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct Store (:logged-in? Bool) (:session app.schema/SessionView) (:reel-length Number) (:attached app.schema/AttachedView)
            :user $ Option app.schema/UserView
            :router app.schema/RouterView
            :count Number
            :color String
          :examples $ []
          :schema $ quote StructDef
        'UiStateValue $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion UiStateValue String (Option String) (Map Tag String)
          :examples $ []
          :schema $ quote UnionDef
        'User $ %{} 'CodeEntry (:doc "|A persisted application user.")
          :code $ quote $ defstruct User (:name String) (:id String)
            :nickname $ Option String
            :avatar $ Option String
            :password String
          :examples $ []
          :schema $ quote StructDef
        'UserView $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct UserView (:name String) (:id String)
            :nickname $ Option String
            :avatar $ Option String
          :examples $ []
          :schema $ quote StructDef
        'database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def database
            Db :sessions ({}) :users ({}) :boards ({}) :settings $ {}
          :examples $ []
          :schema $ quote Db
        'decode-client-message $ %{} 'CodeEntry
          :doc "|Validate one untrusted client value and reconstruct a nominal ClientMessage; direct legacy Op enums remain accepted."
          :code $ quote $ defn decode-client-message (data)
            let
                message data
              if (enum? message)
                match message
                  (:sync/active revision)
                    if (number? revision)
                      Result :ok $ ClientMessage :sync/active revision
                      invalid-message $ str "|Expected numeric active revision, got: " revision
                  (:sync/heartbeat revision)
                    if (number? revision)
                      Result :ok $ ClientMessage :sync/heartbeat revision
                      invalid-message $ str "|Expected numeric heartbeat revision, got: " revision
                  (:sync/idle revision)
                    if (number? revision)
                      Result :ok $ ClientMessage :sync/idle revision
                      invalid-message $ str "|Expected numeric idle revision, got: " revision
                  (:sync/resume revision)
                    if (number? revision)
                      Result :ok $ ClientMessage :sync/resume revision
                      invalid-message $ str "|Expected numeric resume revision, got: " revision
                  (:sync/ack revision)
                    if (number? revision)
                      Result :ok $ ClientMessage :sync/ack revision
                      invalid-message $ str "|Expected numeric acknowledgement revision, got: " revision
                  (:dispatch op)
                    match (decode-operation op)
                      (:ok typed-op)
                        Result :ok $ ClientMessage :dispatch typed-op
                      (:err error) (Result :err error)
                  (:query request-id query)
                    if (string? request-id)
                      match (app.schema/decode-query query)
                        (:ok typed-query)
                          Result :ok $ ClientMessage :query request-id typed-query
                        (:err error) (Result :err error)
                      invalid-message $ str "|Invalid query request id: " message
                  (:part/resync key)
                    match (decode-partition-key key)
                      (:ok typed-key)
                        Result :ok $ ClientMessage :part/resync typed-key
                      (:err error) (Result :err error)
                  (:part/ack key epoch revision)
                    match (decode-partition-key key)
                      (:ok typed-key)
                        if
                          and (number? epoch) (number? revision)
                          Result :ok $ ClientMessage :part/ack typed-key epoch revision
                          invalid-message $ str "|Invalid partition acknowledgement: " message
                      (:err error) (Result :err error)
                  _ $ match (decode-operation message)
                    (:ok typed-op)
                      Result :ok $ ClientMessage :dispatch typed-op
                    (:err error) (Result :err error)
                invalid-message $ str "|Expected-enum-message: " message
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result ClientMessage MessageDecodeError
            :generics Input
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |decodes-sync-control)
              :code $ quote $ assert=
                Result :ok $ ClientMessage :sync/ack 7
                decode-client-message $ :: :sync/ack 7
              :tags $ #{} :server
            %{} 'TestEntry (:name |accepts-legacy-direct-op)
              :code $ quote $ assert=
                Result :ok $ ClientMessage :dispatch $ Op :effect/ping
                decode-client-message $ Op :effect/ping
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-invalid-revision)
              :code $ quote $ match
                decode-client-message $ :: :sync/active |bad
                (:err error)
                  match error $
                    :invalid detail
                    starts-with? detail "|Expected numeric active revision"
                _ false
              :tags $ #{} :server
            %{} 'TestEntry (:name |decodes-named-wire-operation)
              :code $ quote $ let
                  msg $ ClientMessage :dispatch $ Op :effect/ping
                assert= (Result :ok msg)
                  try-parse-cirru-edn-as (format-cirru-edn msg) app.schema/ClientMessage
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-non-enum-scalar)
              :code $ quote $ assert= true
                match (decode-client-message 42)
                  (:err _) true
                  _ false
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-non-enum-map)
              :code $ quote $ assert= true
                match
                  decode-client-message $ {}
                  (:err _) true
                  _ false
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-non-enum-list)
              :code $ quote $ assert= true
                match
                  decode-client-message $ [] :effect/ping
                  (:err _) true
                  _ false
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-non-enum-dispatch-payload)
              :code $ quote $ assert= true
                match
                  decode-client-message $ :: :dispatch 42
                  (:err _) true
                  _ false
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |decodes-partition-and-query-messages)
              :code $ quote $ let
                  m1 $ ClientMessage :part/ack (PartitionKey :board |b1) 2 5
                  m2 $ ClientMessage :part/resync $ PartitionKey :lobby
                  m3 $ ClientMessage :query |q1 $ Query :card-detail |b1 |c1
                  m4 $ ClientMessage :query |q2 $ Query :history None 20
                assert= (Result :ok m1)
                  try-parse-cirru-edn-as (format-cirru-edn m1) app.schema/ClientMessage
                assert= (Result :ok m2)
                  try-parse-cirru-edn-as (format-cirru-edn m2) app.schema/ClientMessage
                assert= (Result :ok m3)
                  try-parse-cirru-edn-as (format-cirru-edn m3) app.schema/ClientMessage
                assert= (Result :ok m4)
                  try-parse-cirru-edn-as (format-cirru-edn m4) app.schema/ClientMessage
              :tags $ #{} :server
        'decode-database $ %{} 'CodeEntry
          :doc "|Deeply validate a wire or legacy bare-map database and reconstruct nominal Db, Session, User, Router, and Message values."
          :code $ quote $ defn decode-database (data)
            let
                source $ match (try-struct->map data)
                  (:some m) m
                  (:none) data
              if (map? source)
                let
                    sessions-data $ .unwrap-or (get source :sessions) ({})
                    users-data $ .unwrap-or (get source :users) ({})
                    boards-data $ .unwrap-or (get source :boards) ({})
                    settings-data $ .unwrap-or (get source :settings) ({})
                  match (decode-sessions sessions-data |db.sessions)
                    (:err error) (Result :err error)
                    (:ok sessions)
                      match (decode-users users-data |db.users)
                        (:err error) (Result :err error)
                        (:ok users)
                          match
                            try-decode-map-as (struct-tree-input boards-data) (Map String app.feature.kanban.schema/Board)
                            (:err detail)
                              Result :err $ DatabaseDecodeError :invalid |db.boards detail
                            (:ok boards)
                              match
                                try-decode-map-as (struct-tree-input settings-data) (Map String app.feature.kanban.schema/UserSettings)
                                (:err detail)
                                  Result :err $ DatabaseDecodeError :invalid |db.settings detail
                                (:ok settings)
                                  Result :ok $ Db :sessions sessions :users users :boards boards :settings settings
                Result :err $ DatabaseDecodeError :invalid |db "|Expected database map or struct"
          :examples $ []
          :schema $ quote $ Fn T
            -> $ Result Db DatabaseDecodeError
            :generics T
            :open :decode
          :tags $ #{} :scaffold
          :tests $ []
            %{} 'TestEntry (:name |decodes-legacy-bare-map)
              :code $ quote $ let
                  legacy $ {}
                    :sessions $ {} $ 1
                      {} (:id 1) (:user-id |u1) (:nickname None)
                        :router $ {} $ :name :profile
                        :messages $ {} $ |m1
                          {} (:id |m1) (:text |hello)
                    :users $ {} $ |u1
                      {} (:id |u1) (:name |demo) (:nickname None) (:avatar None) (:password |hash)
                match (decode-database legacy)
                  (:ok db)
                    do
                      assert= true $ &struct:matches? db Db
                      assert= true $ &struct:matches?
                        .unwrap $ get (:sessions db) 1
                        , Session
                      assert= true $ &struct:matches?
                        .unwrap $ get (:users db) |u1
                        , User
                  (:err error) (raise |Unexpected-decode-failure)
              :tags $ #{} :schema :server
            %{} 'TestEntry (:name |rejects-corrupt-nested-message)
              :code $ quote $ let
                  corrupt $ {}
                    :sessions $ {} $ 1
                      {} (:id 1)
                        :router $ {} $ :name :home
                        :messages $ {} $ |m1
                          {} (:id |m1) (:text 42)
                    :users $ {}
                assert=
                  Result :err $ DatabaseDecodeError :invalid |db.sessions.1.messages.m1.text "|Expected String"
                  decode-database corrupt
              :tags $ #{} :schema :server
            %{} 'TestEntry (:name |rejects-corrupt-nested-user)
              :code $ quote $ let
                  corrupt $ {}
                    :sessions $ {}
                    :users $ {} $ |u1
                      {} (:id |u1) (:name |demo) (:password 42)
                assert=
                  Result :err $ DatabaseDecodeError :invalid |db.users.u1.password "|Expected String"
                  decode-database corrupt
              :tags $ #{} :schema :server
            %{} 'TestEntry (:name |rejects-non-database-value)
              :code $ quote $ assert=
                Result :err $ DatabaseDecodeError :invalid |db "|Expected database map or struct"
                decode-database 42
              :tags $ #{} :server
            %{} 'TestEntry (:name |legacy-storage-gains-empty-kanban)
              :code $ quote $ match
                decode-database $ {}
                  :users $ {}
                  :sessions $ {}
                (:ok db)
                  do
                    assert= ({}) (:boards db)
                    assert= ({}) (:settings db)
                (:err _e) (raise |Expected-legacy-db-to-decode)
              :tags $ #{} :schema :server
            %{} 'TestEntry (:name |kanban-roundtrip-and-corrupt-card)
              :code $ quote $ let
                  card $ app.feature.kanban.schema/Card :id |c1 :column-id |col1 :rank 1 :title |Task :detail-rev 0 :updated-at 1 :updated-by |u1
                  col $ app.feature.kanban.schema/Column :id |col1 :title |Todo :rank 1
                  board $ app.feature.kanban.schema/Board :id |b1 :title |Plan :created-at 1 :columns
                    {} $ |col1 col
                    , :cards $ {} (|c1 card)
                  db $ Db :sessions ({}) :users ({}) :boards
                    {} $ |b1 board
                    , :settings $ {}
                  text $ format-cirru-edn db
                  corrupt $ .replace text "|:rank 1" "|:rank |bad"
                assert= (Result :ok db) (try-parse-cirru-edn-as text app.schema/Db)
                assert= true $ match (try-parse-cirru-edn-as corrupt app.schema/Db)
                  (:err _) true
                  _ false
              :tags $ #{} :schema :server
        'decode-domain-operation $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-domain-operation (data)
            if (enum? data)
              match (decode-operation data)
                (:err error) (Result :err error)
                (:ok op)
                  match op
                    (:session/connect)
                      Result :ok $ DomainOp :session/connect
                    (:session/disconnect)
                      Result :ok $ DomainOp :session/disconnect
                    (:session/remove-message message)
                      Result :ok $ DomainOp :session/remove-message message
                    (:user/log-in username password)
                      Result :ok $ DomainOp :user/log-in username password
                    (:user/sign-up username password)
                      Result :ok $ DomainOp :user/sign-up username password
                    (:user/log-out)
                      Result :ok $ DomainOp :user/log-out
                    (:router/change router)
                      Result :ok $ DomainOp :router/change router
                    (:kanban kanban-op)
                      Result :ok $ DomainOp :kanban kanban-op
                    _ $ invalid-message |Expected-domain-operation
              invalid-message |Expected-domain-operation
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result DomainOp MessageDecodeError
            :generics Input
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |reconstructs-legacy-router-operation)
              :code $ quote $ assert=
                Result :ok $ DomainOp :router/change $ Router :name :profile :target None
                decode-domain-operation $ Op :router/change $ Router :name :profile :target None
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-effects-and-scalars)
              :code $ quote $ do
                assert=
                  Result :err $ MessageDecodeError :invalid |Expected-domain-operation
                  decode-domain-operation $ Op :effect/persist
                assert=
                  Result :err $ MessageDecodeError :invalid |Expected-domain-operation
                  decode-domain-operation 42
              :tags $ #{} :server
        'decode-message $ %{} 'CodeEntry (:doc "|Decode and validate one stored message.")
          :code $ quote $ defn decode-message (data path)
            let
                source $ match (try-struct->map data)
                  (:some m) m
                  (:none) data
              if (map? source)
                match (get source :id)
                  (:none)
                    Result :err $ DatabaseDecodeError :invalid (str path |.id) "|Expected String"
                  (:some id)
                    if-not (string? id)
                      Result :err $ DatabaseDecodeError :invalid (str path |.id) "|Expected String"
                      match (get source :text)
                        (:none)
                          Result :err $ DatabaseDecodeError :invalid (str path |.text) "|Expected String"
                        (:some text)
                          if (string? text)
                            Result :ok $ Message :id id :text text
                            Result :err $ DatabaseDecodeError :invalid (str path |.text) "|Expected String"
                Result :err $ DatabaseDecodeError :invalid path "|Expected Message map or struct"
          :examples $ []
          :schema $ quote $ Fn T String
            -> $ Result Message DatabaseDecodeError
            :generics T
            :open :decode
          :tags $ #{} :scaffold
        'decode-messages $ %{} 'CodeEntry
          :doc "|Decode a keyed message collection and validate every nested value."
          :code $ quote $ defn decode-messages (data path)
            if-not (map? data)
              Result :err $ DatabaseDecodeError :invalid path "|Expected message Map"
              .foldl (map-entries data)
                assert-type
                  Result :ok $ {}
                  Result (Map String Message) DatabaseDecodeError
                fn (acc pair)
                  fn-type $ Fn
                    Result (Map String Message) DatabaseDecodeError
                    MapEntry K V
                    -> $ Result (Map String Message) DatabaseDecodeError
                    :generics K V
                  match acc
                    (:err error) (Result :err error)
                    (:ok messages)
                      let
                          id $ :key pair
                          value $ :value pair
                        if-not (string? id)
                          Result :err $ DatabaseDecodeError :invalid path "|Expected String message key"
                          let
                              decoded $ decode-message value $ str path |. id
                            match decoded
                              (:err error) (Result :err error)
                              (:ok message)
                                if
                                  = id $ :id message
                                  Result :ok $ assoc messages id message
                                  Result :err $ DatabaseDecodeError :invalid (str path |. id |.id) "|Message id must match map key"
          :examples $ []
          :schema $ quote $ Fn T String
            -> $ Result (Map String Message) DatabaseDecodeError
            :generics T
            :open :decode
          :tags $ #{} :scaffold
          :tests $ [] $ %{} 'TestEntry (:name |rejects-mismatched-message-key)
            :code $ quote $ assert=
              Result :err $ DatabaseDecodeError :invalid |messages.m1.id "|Message id must match map key"
              decode-messages
                {} $ |m1 $ {} (:id |m2) (:text |hello)
                , |messages
            :tags $ #{} :schema :server
        'decode-operation $ %{} 'CodeEntry
          :doc "|Reconstruct a nominal application Op from an untrusted or legacy enum value."
          :code $ quote $ defn decode-operation (data)
            match (try-decode-map-as data 'app.schema/Op)
              (:ok op) (Result :ok op)
              (:err detail)
                invalid-message $ str "|Invalid operation: " detail
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result Op MessageDecodeError
            :generics Input
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |decodes-concrete-domain-payloads)
              :code $ quote $ do
                assert=
                  Result :ok $ Op :router/change $ Router :name :profile :target None
                  decode-operation $ Op :router/change $ Router :name :profile :target None
                assert=
                  Result :ok $ Op :session/remove-message $ RemoveMessage :id |m1
                  decode-operation $ Op :session/remove-message $ RemoveMessage :id |m1
                assert= true $ match (decode-operation 42)
                  (:err _) true
                  _ false
              :tags $ #{} :protocol :schema
            %{} 'TestEntry (:name |accepts-mixed-state-cursor)
              :code $ quote $ let
                  empty-state $ assert-type ({}) (Map Tag String)
                assert=
                  Result :ok $ Op :states ([] :field |id 7) empty-state
                  decode-operation $ Op :states ([] :field |id 7) empty-state
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-scalar-state-cursor)
              :code $ quote $ assert= true
                match
                  decode-operation $ :: :states 42 $ {}
                  (:err _) true
                  _ false
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-non-enum-scalar)
              :code $ quote $ assert= true
                match (decode-operation 42)
                  (:err _) true
                  _ false
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-non-enum-map)
              :code $ quote $ assert= true
                match
                  decode-operation $ {}
                  (:err _) true
                  _ false
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-non-enum-list)
              :code $ quote $ assert= true
                match
                  decode-operation $ [] :effect/ping
                  (:err _) true
                  _ false
              :tags $ #{} :client :server
        'decode-optional-string $ %{} 'CodeEntry
          :doc "|Normalize a persisted optional string from missing, nil, legacy String, or nominal Option data."
          :code $ quote $ defn decode-optional-string (data path)
            fn-type $ Fn (Option T) String
              -> $ Result (Option String) DatabaseDecodeError
              :generics T
              :open :decode
            match data
              (:none) (Result :ok None)
              (:some value)
                if (nil? value) (Result :ok None)
                  if (string? value)
                    Result :ok $ Some value
                    if (enum? value)
                      match value
                        (:none) (Result :ok None)
                        (:some item)
                          if (string? item)
                            Result :ok $ Some item
                            Result :err $ DatabaseDecodeError :invalid path "|Expected nil, String, or Option<String>"
                        _ $ Result :err $ DatabaseDecodeError :invalid path "|Expected nil, String, or Option<String>"
                      Result :err $ DatabaseDecodeError :invalid path "|Expected nil, String, or Option<String>"
          :examples $ []
          :schema $ quote $ Fn (Option T) String
            -> $ Result (Option String) DatabaseDecodeError
            :generics T
            :open :decode
          :tags $ #{} :scaffold
        'decode-partition-key $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-partition-key (data)
            let
                key data
              if (enum? key)
                match key
                  (:lobby)
                    Result :ok $ PartitionKey :lobby
                  (:board id)
                    if (string? id)
                      Result :ok $ PartitionKey :board id
                      invalid-message $ str "|Invalid board partition: " key
                  (:user id)
                    if (string? id)
                      Result :ok $ PartitionKey :user id
                      invalid-message $ str "|Invalid user partition: " key
                  _ $ invalid-message $ str "|Unknown partition: " key
                invalid-message $ str "|Expected-enum-partition: " key
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result PartitionKey MessageDecodeError
            :generics Input
            :open :decode
        'decode-partition-view $ %{} 'CodeEntry
          :doc "|Validate a patched partition view against the nominal PartitionView; passed to cumulo-reel.partition/apply-partition-deltas."
          :code $ quote $ defn decode-partition-view (value)
            try-decode-map-as (struct-tree-input value) 'app.schema/PartitionView
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result PartitionView String
            :generics Input
            :open :decode
          :tests $ [] $ %{} 'TestEntry (:name |nominal-enum-payloads-decode)
            :code $ quote $ let
                board $ app.feature.kanban.schema/Board :id |b1 :title |T :created-at 1 :columns
                  {} $ |k $ app.feature.kanban.schema/Column :id |k :title |K :rank 1
                  , :cards $ {}
                view $ PartitionView :board board
                text $ format-cirru-edn view
                bad-text $ .replace text "|(:title |T)" "|(:title 42)"
              assert= (Result :ok view) (try-parse-cirru-edn-as text app.schema/PartitionView)
              assert= (Result :ok view)
                twig-val->partition-view $ partition-view->twig-val view
              assert= true $ match (try-parse-cirru-edn-as bad-text app.schema/PartitionView)
                (:err _) true
                _ false
            :tags $ #{} :client :schema :server
        'decode-patched-store $ %{} 'CodeEntry
          :doc "|Reconstruct a fully validated Store from an isolated patch map; only publish after this succeeds."
          :code $ quote $ defn decode-patched-store (value)
            try-decode-map-as
              ->
                decode-map-as value $ Map Tag Dynamic
                update :session store-struct-input
                update :attached store-struct-input
                update :router store-struct-input
                update :user store-user-input
              , 'app.schema/Store
          :examples $ []
          :schema $ quote $ Fn Dynamic
            -> $ Result Store String
            :open :decode
        'decode-query $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-query (data)
            let
                query data
              if (enum? query)
                match query
                  (:history cursor limit)
                    let
                        typed-cursor $ cond
                            nil? cursor
                            Some None
                          (number? cursor)
                            Some $ Some cursor
                          (enum? cursor)
                            match cursor
                              (:none) (Some None)
                              (:some position)
                                if (number? position)
                                  Some $ Some position
                                  , None
                              _ None
                          true None
                      match typed-cursor
                        (:some valid-cursor)
                          if (number? limit)
                            Result :ok $ Query :history valid-cursor limit
                            invalid-message $ str "|Invalid history limit: " query
                        (:none)
                          invalid-message $ str "|Invalid history cursor: " query
                  (:card-detail board-id card-id)
                    if
                      and (string? board-id) (string? card-id)
                      Result :ok $ Query :card-detail board-id card-id
                      invalid-message $ str "|Invalid card-detail query: " query
                  _ $ invalid-message $ str "|Unknown query: " query
                invalid-message $ str "|Expected-enum-query: " query
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result Query MessageDecodeError
            :generics Input
            :open :decode
        'decode-router $ %{} 'CodeEntry (:doc "|Decode and validate one stored route.")
          :code $ quote $ defn decode-router (data path)
            let
                source $ match (try-struct->map data)
                  (:some m) m
                  (:none) data
              if (map? source)
                match (get source :name)
                  (:none)
                    Result :err $ DatabaseDecodeError :invalid (str path |.name) "|Expected Tag"
                  (:some name)
                    if (tag? name)
                      match
                        decode-optional-string (get source :target) (str path |.target)
                        (:ok target)
                          Result :ok $ Router :name name :target target
                        (:err error) (Result :err error)
                      Result :err $ DatabaseDecodeError :invalid (str path |.name) "|Expected Tag"
                Result :err $ DatabaseDecodeError :invalid path "|Expected Router map or struct"
          :examples $ []
          :schema $ quote $ Fn T String
            -> $ Result Router DatabaseDecodeError
            :generics T
            :open :decode
          :tags $ #{} :scaffold
        'decode-server-message $ %{} 'CodeEntry
          :doc "|Validate one untrusted server value and reconstruct a nominal ServerMessage."
          :code $ quote $ defn decode-server-message (data)
            match (try-decode-map-as data 'app.schema/ServerMessage)
              (:ok msg) (Result :ok msg)
              (:err detail)
                invalid-message $ str "|Invalid server message: " detail
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result ServerMessage MessageDecodeError
            :generics Input
            :features :js-ffi
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |decodes-pong)
              :code $ quote $ assert=
                Result :ok $ ServerMessage :effect/pong
                decode-server-message $ ServerMessage :effect/pong
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-invalid-patch-payload)
              :code $ quote $ match
                decode-server-message $ :: :patch 1 2 :bad
                (:err error)
                  match error $
                    :invalid detail
                    starts-with? detail "|Invalid patch envelope"
                _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |decodes-named-wire-pong)
              :code $ quote $ assert=
                Result :ok $ ServerMessage :effect/pong
                try-parse-cirru-edn-as
                  format-cirru-edn $ ServerMessage :effect/pong
                  , app.schema/ServerMessage
              :tags $ #{} :client
            %{} 'TestEntry (:name |validates-nominal-patch-list)
              :code $ quote $ let
                  msg $ ServerMessage :patch 3 4 $ []
                    TwigChange :replace $ TwigVal :number 1
                assert= (Result :ok msg) (decode-server-message msg)
              :tags $ #{} :client
            %{} 'TestEntry (:name |decodes-validated-store-snapshot)
              :code $ quote $ let
                  db app.schema/database
                  store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                  msg $ ServerMessage :snapshot 1 store
                assert= (Result :ok msg) (decode-server-message msg)
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-corrupt-nominal-store-snapshot)
              :code $ quote $ let
                  db app.schema/database
                  store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                  bad-text $ .replace
                    format-cirru-edn $ ServerMessage :snapshot 1 store
                    , "|(:count 0)" "|(:count |bad)"
                assert= true $ match (try-parse-cirru-edn-as bad-text app.schema/ServerMessage)
                  (:err _) true
                  _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-non-enum-envelope)
              :code $ quote $ assert= true
                match (decode-server-message 42)
                  (:err error) true
                  _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-non-enum-patch-entry)
              :code $ quote $ assert= true
                match
                  decode-server-message $ :: :patch 1 2 $ [] 42
                  (:err error) true
                  _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-corrupt-nominal-patch-payload)
              :code $ quote $ let
                  bad-text "|%:: 'ServerMessage :patch 3 4 $ [] $ %:: 'TwigChange :vec-drop |bad"
                assert= true $ match (try-parse-cirru-edn-as bad-text app.schema/ServerMessage)
                  (:err _) true
                  _ false
              :tags $ #{} :client
        'decode-session $ %{} 'CodeEntry (:doc "|Decode and deeply validate one stored session.")
          :code $ quote $ defn decode-session (data path)
            let
                source $ match (try-struct->map data)
                  (:some m) m
                  (:none) data
              if (map? source)
                match (get source :id)
                  (:none)
                    Result :err $ DatabaseDecodeError :invalid (str path |.id) "|Expected Number"
                  (:some id)
                    if-not (number? id)
                      Result :err $ DatabaseDecodeError :invalid (str path |.id) "|Expected Number"
                      let
                          user-id-result $ decode-optional-string (get source :user-id) (str path |.user-id)
                          nickname-result $ decode-optional-string (get source :nickname) (str path |.nickname)
                          router-data $ .unwrap-or (get source :router)
                            {} $ :name :home
                          messages-data $ .unwrap-or (get source :messages) ({})
                          router-result $ decode-router router-data $ str path |.router
                          messages-result $ decode-messages messages-data $ str path |.messages
                        match user-id-result
                          (:err error) (Result :err error)
                          (:ok user-id)
                            match nickname-result
                              (:err error) (Result :err error)
                              (:ok nickname)
                                match router-result
                                  (:err error) (Result :err error)
                                  (:ok typed-router)
                                    match messages-result
                                      (:err error) (Result :err error)
                                      (:ok typed-messages)
                                        Result :ok $ Session :user-id user-id :id id :nickname nickname :router typed-router :messages typed-messages
                Result :err $ DatabaseDecodeError :invalid path "|Expected Session map or struct"
          :examples $ []
          :schema $ quote $ Fn T String
            -> $ Result Session DatabaseDecodeError
            :generics T
            :open :decode
          :tags $ #{} :scaffold
        'decode-sessions $ %{} 'CodeEntry
          :doc "|Decode a keyed session collection and validate every nested value."
          :code $ quote $ defn decode-sessions (data path)
            if-not (map? data)
              Result :err $ DatabaseDecodeError :invalid path "|Expected session Map"
              .foldl (map-entries data)
                assert-type
                  Result :ok $ {}
                  Result (Map Number Session) DatabaseDecodeError
                fn (acc pair)
                  fn-type $ Fn
                    Result (Map Number Session) DatabaseDecodeError
                    MapEntry K V
                    -> $ Result (Map Number Session) DatabaseDecodeError
                    :generics K V
                  match acc
                    (:err error) (Result :err error)
                    (:ok sessions)
                      let
                          id $ :key pair
                          value $ :value pair
                        if-not (number? id)
                          Result :err $ DatabaseDecodeError :invalid path "|Expected Number session key"
                          let
                              decoded $ decode-session value $ str path |. id
                            match decoded
                              (:err error) (Result :err error)
                              (:ok session)
                                if
                                  = id $ :id session
                                  Result :ok $ assoc sessions id session
                                  Result :err $ DatabaseDecodeError :invalid (str path |. id |.id) "|Session id must match map key"
          :examples $ []
          :schema $ quote $ Fn T String
            -> $ Result (Map Number Session) DatabaseDecodeError
            :generics T
            :open :decode
          :tags $ #{} :scaffold
          :tests $ [] $ %{} 'TestEntry (:name |rejects-mismatched-session-key)
            :code $ quote $ let
                sessions $ {} $ 1
                  {} (:id 2) (:user-id None) (:nickname None)
                    :router $ {} $ :name :home
                    :messages $ {}
              assert= true $ match (decode-sessions sessions |sessions)
                (:err _) true
                _ false
            :tags $ #{} :schema :server
        'decode-store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-store (value)
            match (try-struct->map value)
              (:none) (Result :err |Expected-nominal-Store)
              (:some m)
                if (contains? m :logged-in?)
                  try-decode-map-as (store-struct-input value) 'app.schema/Store
                  Result :err |Expected-nominal-Store
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result Store String
            :generics Input
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |accepts-complete-nominal-store)
              :code $ quote $ let
                  db app.schema/database
                  store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                assert= (Result :ok store) (decode-store store)
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-invalid-root)
              :code $ quote $ assert= (Result :err |Expected-nominal-Store) (decode-store |wrong-root)
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-invalid-scalar-field)
              :code $ quote $ let
                  db app.schema/database
                  store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                  bad-text $ .replace (format-cirru-edn store) "|(:count 0)" "|(:count |bad)"
                assert= true $ match (try-parse-cirru-edn-as bad-text app.schema/Store)
                  (:err _) true
                  _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-invalid-nested-field)
              :code $ quote $ let
                  db app.schema/database
                  store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                  bad-text $ .replace (format-cirru-edn store) "|(:name :home)" "|(:name 42)"
                assert= true $ match (try-parse-cirru-edn-as bad-text app.schema/Store)
                  (:err _) true
                  _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-invalid-optional-user)
              :code $ quote $ let
                  db app.schema/database
                  store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                  bad-text $ .replace (format-cirru-edn store) "|:user (%:: 'Option :none)" "|:user |bad"
                  bad-text2 $ if
                    = bad-text $ format-cirru-edn store
                    , "|%{} 'Store (:user |bad)" bad-text
                assert= true $ match (try-parse-cirru-edn-as bad-text2 app.schema/Store)
                  (:err _) true
                  _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |preserves-open-router-payload)
              :code $ quote $ let
                  db app.schema/database
                  store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                  with-members $ struct-with store $ :router
                    struct-with (:router store)
                      :data $ Some $ {}
                        1 $ Some |demo
                assert= (Result :ok with-members) (decode-store with-members)
                assert= (Result :ok with-members)
                  twig-val->store $ store->twig-val with-members
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-corrupt-message-field)
              :code $ quote $ let
                  bad-text $ .replace
                    format-cirru-edn $ MessageView :id |m1 :text |ok
                    , "|(:text |ok)" "|(:text 42)"
                assert= true $ match (try-parse-cirru-edn-as bad-text app.schema/MessageView)
                  (:err _) true
                  _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-corrupt-present-user)
              :code $ quote $ let
                  bad-text $ .replace
                    format-cirru-edn $ UserView :id |u1 :name |demo :nickname None :avatar None
                    , "|(:id |u1)" "|(:id 42)"
                assert= true $ match (try-parse-cirru-edn-as bad-text app.schema/UserView)
                  (:err _) true
                  _ false
              :tags $ #{} :client
        'decode-typed-server-message $ %{} 'CodeEntry
          :doc "|Validate partition and query envelopes against the nominal ServerMessage schema after ws-edn class mapping; nested views, deltas and replies are checked field by field."
          :code $ quote $ defn decode-typed-server-message (message)
            match
              try-decode-map-as (struct-tree-input message) 'app.schema/ServerMessage
              (:ok typed) (Result :ok typed)
              (:err detail)
                invalid-message $ str "|Invalid server message: " detail
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Result ServerMessage MessageDecodeError
            :generics Input
            :open :decode
        'decode-user $ %{} 'CodeEntry (:doc "|Decode and validate one stored user.")
          :code $ quote $ defn decode-user (data path)
            let
                source $ match (try-struct->map data)
                  (:some m) m
                  (:none) data
              if (map? source)
                match (get source :name)
                  (:none)
                    Result :err $ DatabaseDecodeError :invalid (str path |.name) "|Expected String"
                  (:some name)
                    if-not (string? name)
                      Result :err $ DatabaseDecodeError :invalid (str path |.name) "|Expected String"
                      match (get source :id)
                        (:none)
                          Result :err $ DatabaseDecodeError :invalid (str path |.id) "|Expected String"
                        (:some id)
                          if-not (string? id)
                            Result :err $ DatabaseDecodeError :invalid (str path |.id) "|Expected String"
                            let
                                nickname-result $ decode-optional-string (get source :nickname) (str path |.nickname)
                                avatar-result $ decode-optional-string (get source :avatar) (str path |.avatar)
                              match nickname-result
                                (:err error) (Result :err error)
                                (:ok nickname)
                                  match avatar-result
                                    (:err error) (Result :err error)
                                    (:ok avatar)
                                      match (get source :password)
                                        (:none)
                                          Result :err $ DatabaseDecodeError :invalid (str path |.password) "|Expected String"
                                        (:some password)
                                          if (string? password)
                                            Result :ok $ User :name name :id id :nickname nickname :avatar avatar :password password
                                            Result :err $ DatabaseDecodeError :invalid (str path |.password) "|Expected String"
                Result :err $ DatabaseDecodeError :invalid path "|Expected User map or struct"
          :examples $ []
          :schema $ quote $ Fn T String
            -> $ Result User DatabaseDecodeError
            :generics T
            :open :decode
          :tags $ #{} :scaffold
        'decode-users $ %{} 'CodeEntry
          :doc "|Decode a keyed user collection and validate every nested value."
          :code $ quote $ defn decode-users (data path)
            if-not (map? data)
              Result :err $ DatabaseDecodeError :invalid path "|Expected user Map"
              .foldl (map-entries data)
                assert-type
                  Result :ok $ {}
                  Result (Map String User) DatabaseDecodeError
                fn (acc pair)
                  fn-type $ Fn
                    Result (Map String User) DatabaseDecodeError
                    MapEntry K V
                    -> $ Result (Map String User) DatabaseDecodeError
                    :generics K V
                  match acc
                    (:err error) (Result :err error)
                    (:ok users)
                      let
                          id $ :key pair
                          value $ :value pair
                        if-not (string? id)
                          Result :err $ DatabaseDecodeError :invalid path "|Expected String user key"
                          let
                              decoded $ decode-user value $ str path |. id
                            match decoded
                              (:err error) (Result :err error)
                              (:ok user)
                                if
                                  = id $ :id user
                                  Result :ok $ assoc users id user
                                  Result :err $ DatabaseDecodeError :invalid (str path |. id |.id) "|User id must match map key"
          :examples $ []
          :schema $ quote $ Fn T String
            -> $ Result (Map String User) DatabaseDecodeError
            :generics T
            :open :decode
          :tags $ #{} :scaffold
          :tests $ [] $ %{} 'TestEntry (:name |rejects-mismatched-user-key)
            :code $ quote $ let
                users $ {} $ |u1
                  {} (:id |u2) (:name |demo) (:nickname None) (:avatar None) (:password |hash)
              assert= true $ match (decode-users users |users)
                (:err _) true
                _ false
            :tags $ #{} :schema :server
        'invalid-message $ %{} 'CodeEntry
          :doc "|Build a typed decode failure while preserving the expected success type."
          :code $ quote $ defn invalid-message (detail)
            Result :err $ MessageDecodeError :invalid detail
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result T MessageDecodeError
            :generics T
        'partition-view->twig-val $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn partition-view->twig-val (view)
            match view
              (:missing)
                TwigVal :map $ [] $ twig-entry-tag |kind (TwigVal :tag |missing)
              (:lobby lobby)
                let
                    boards $ :boards lobby
                    board-entries $ -> boards (.keys) (.to-list)
                      .map $ fn (k)
                        fn-type $ Fn String $ -> TwigEntry
                        let
                            b $ .unwrap $ .get boards k
                          twig-entry-str k $ TwigVal :map $ []
                            twig-entry-tag |id $ TwigVal :string $ :id b
                            twig-entry-tag |title $ TwigVal :string $ :title b
                            twig-entry-tag |card-count $ TwigVal :number $ :card-count b
                    online $ :online lobby
                    online-entries $ -> online (.keys) (.to-list)
                      .map $ fn (k)
                        fn-type $ Fn String $ -> TwigEntry
                        twig-entry-str k $ TwigVal :string $ .unwrap (.get online k)
                  TwigVal :map $ []
                    twig-entry-tag |kind $ TwigVal :tag |lobby
                    twig-entry-tag |boards $ TwigVal :map board-entries
                    twig-entry-tag |online $ TwigVal :map online-entries
              (:board board)
                let
                    cols $ :columns board
                    col-entries $ -> cols (.keys) (.to-list)
                      .map $ fn (k)
                        fn-type $ Fn String $ -> TwigEntry
                        let
                            c $ .unwrap $ .get cols k
                          twig-entry-str k $ TwigVal :map $ []
                            twig-entry-tag |id $ TwigVal :string $ :id c
                            twig-entry-tag |title $ TwigVal :string $ :title c
                            twig-entry-tag |rank $ TwigVal :number $ :rank c
                    cards $ :cards board
                    card-entries $ -> cards (.keys) (.to-list)
                      .map $ fn (k)
                        fn-type $ Fn String $ -> TwigEntry
                        let
                            c $ .unwrap $ .get cards k
                          twig-entry-str k $ TwigVal :map $ []
                            twig-entry-tag |id $ TwigVal :string $ :id c
                            twig-entry-tag |column-id $ TwigVal :string $ :column-id c
                            twig-entry-tag |rank $ TwigVal :number $ :rank c
                            twig-entry-tag |title $ TwigVal :string $ :title c
                            twig-entry-tag |detail-rev $ TwigVal :number $ :detail-rev c
                            twig-entry-tag |updated-at $ TwigVal :number $ :updated-at c
                            twig-entry-tag |updated-by $ TwigVal :string $ :updated-by c
                  TwigVal :map $ []
                    twig-entry-tag |kind $ TwigVal :tag |board
                    twig-entry-tag |id $ TwigVal :string $ :id board
                    twig-entry-tag |title $ TwigVal :string $ :title board
                    twig-entry-tag |created-at $ TwigVal :number $ :created-at board
                    twig-entry-tag |columns $ TwigVal :map col-entries
                    twig-entry-tag |cards $ TwigVal :map card-entries
              (:user u)
                let
                    s $ :settings u
                  TwigVal :map $ []
                    twig-entry-tag |kind $ TwigVal :tag |user
                    twig-entry-tag |id $ TwigVal :string $ :id u
                    twig-entry-tag |name $ TwigVal :string $ :name u
                    twig-entry-tag |settings $ TwigVal :map $ []
                      twig-entry-tag |compact? $ TwigVal :bool $ :compact? s
                      twig-entry-tag |accent $ TwigVal :string $ :accent s
                    twig-entry-tag |history-rev $ TwigVal :number $ :history-rev u
          :examples $ []
          :schema $ quote $ Fn PartitionView (-> TwigVal)
        'router $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def router (Router :name :home :target None)
          :examples $ []
          :schema $ quote Router
        'router-view->twig-val $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn router-view->twig-val (r)
            let
                data-val $ match (:data r)
                  (:none) (TwigVal :nil)
                  (:some members)
                    TwigVal :map $ -> members (.keys) (.to-list)
                      .map $ fn (sid)
                        fn-type $ Fn Number $ -> TwigEntry
                        twig-entry-num sid $ twig-opt-str $ .unwrap (get members sid)
                child-val $ match (:router r)
                  (:none) (TwigVal :nil)
                  (:some child) (router-view->twig-val child)
              TwigVal :map $ []
                twig-entry-tag |name $ TwigVal :tag $ slice
                  str $ :name r
                  , 1
                twig-entry-tag |target $ twig-opt-str $ :target r
                twig-entry-tag |data data-val
                twig-entry-tag |router child-val
          :examples $ []
          :schema $ quote $ Fn RouterView (-> TwigVal)
        'session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def session
            Session :user-id None :id 0 :nickname None :router router :messages $ {}
          :examples $ []
          :schema $ quote Session
        'session-view->twig-val $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn session-view->twig-val (s)
            let
                msgs $ :messages s
                msg-entries $ -> msgs (.keys) (.to-list)
                  .map $ fn (k)
                    fn-type $ Fn String $ -> TwigEntry
                    let
                        m $ .unwrap $ .get msgs k
                      twig-entry-str k $ TwigVal :map $ []
                        twig-entry-tag |id $ TwigVal :string $ :id m
                        twig-entry-tag |text $ TwigVal :string $ :text m
              TwigVal :map $ []
                twig-entry-tag |user-id $ twig-opt-str $ :user-id s
                twig-entry-tag |id $ match (:id s)
                  (:some n) (TwigVal :number n)
                  (:none) (TwigVal :nil)
                twig-entry-tag |nickname $ twig-opt-str $ :nickname s
                twig-entry-tag |router $ router-view->twig-val $ :router s
                twig-entry-tag |messages $ TwigVal :map msg-entries
          :examples $ []
          :schema $ quote $ Fn SessionView (-> TwigVal)
        'store->twig-val $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn store->twig-val (store)
            let
                att $ :attached store
                user-val $ match (:user store)
                  (:none) (TwigVal :nil)
                  (:some u)
                    TwigVal :map $ []
                      twig-entry-tag |name $ TwigVal :string $ :name u
                      twig-entry-tag |id $ TwigVal :string $ :id u
                      twig-entry-tag |nickname $ twig-opt-str $ :nickname u
                      twig-entry-tag |avatar $ twig-opt-str $ :avatar u
              TwigVal :map $ []
                twig-entry-tag |logged-in? $ TwigVal :bool $ :logged-in? store
                twig-entry-tag |session $ session-view->twig-val $ :session store
                twig-entry-tag |reel-length $ TwigVal :number $ :reel-length store
                twig-entry-tag |attached $ TwigVal :map $ []
                  twig-entry-tag |type $ TwigVal :tag $ slice
                    str $ :type att
                    , 1
                  twig-entry-tag |content $ TwigVal :string $ :content att
                twig-entry-tag |user user-val
                twig-entry-tag |router $ router-view->twig-val $ :router store
                twig-entry-tag |count $ TwigVal :number $ :count store
                twig-entry-tag |color $ TwigVal :string $ :color store
          :examples $ []
          :schema $ quote $ Fn Store (-> TwigVal)
        'store-message-input $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn store-message-input (value)
            if (map? value)
              filter-map-kv
                decode-map-as value $ Map Dynamic Dynamic
                fn (key item)
                  fn-type $ Fn Dynamic Dynamic $ -> (MapEntryDecision Dynamic Dynamic)
                  MapEntryDecision :keep key $ store-struct-input item
              , value
          :examples $ []
          :schema $ quote $ Fn Dynamic (-> Dynamic) (:open :decode)
        'store-struct-input $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn store-struct-input (value)
            match (try-struct->map value)
              (:none) value
              (:some m)
                cond
                    contains? m :logged-in?
                    -> m (update :session store-struct-input) (update :attached store-struct-input) (update :router store-struct-input) (update :user store-user-input)
                  (contains? m :messages)
                    -> m (update :router store-struct-input) (update :messages store-message-input)
                  true m
          :examples $ []
          :schema $ quote $ Fn Dynamic (-> Dynamic) (:open :decode)
        'store-user-input $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn store-user-input (value)
            if
              and (enum? value)
                = (enum-definition value) (Some Option)
              match value
                (:some user)
                  Some $ store-struct-input user
                (:none) value
                _ value
              , value
          :examples $ []
          :schema $ quote $ Fn Dynamic (-> Dynamic) (:open :decode)
        'twig-val->partition-view $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-val->partition-view (tv)
            match tv
              (:map entries)
                match
                  twig-map-find entries $ TwigKey :tag |kind
                  (:none) (Result :err "|PartitionView missing :kind")
                  (:some kv)
                    match kv
                      (:tag k)
                        match k
                          |missing $ Result :ok $ PartitionView :missing
                          |lobby $ let
                              boards-res $ match
                                twig-map-find entries $ TwigKey :tag |boards
                                (:none)
                                  Result :ok $ assert-type ({}) (Map String app.feature.kanban.schema/BoardBrief)
                                (:some bv)
                                  match bv
                                    (:map bentries)
                                      let
                                          init $ Result :ok $ assert-type ({}) (Map String app.feature.kanban.schema/BoardBrief)
                                        foldl bentries init $ fn (acc entry)
                                          fn-type $ Fn
                                            Result (Map String app.feature.kanban.schema/BoardBrief) String
                                            , TwigEntry $ ->
                                              Result (Map String app.feature.kanban.schema/BoardBrief) String
                                          match acc
                                            (:err e) (Result :err e)
                                            (:ok m)
                                              match (:key entry)
                                                (:string bk)
                                                  match (:val entry)
                                                    (:map bf)
                                                      let
                                                          bid $ match
                                                            twig-map-find bf $ TwigKey :tag |id
                                                            (:some v)
                                                              match v
                                                                (:string s) (Result :ok s)
                                                                _ $ Result :err "|BoardBrief :id"
                                                            (:none) (Result :err "|BoardBrief missing :id")
                                                          btitle $ match
                                                            twig-map-find bf $ TwigKey :tag |title
                                                            (:some v)
                                                              match v
                                                                (:string s) (Result :ok s)
                                                                _ $ Result :err "|BoardBrief :title"
                                                            (:none) (Result :err "|BoardBrief missing :title")
                                                          bcnt $ match
                                                            twig-map-find bf $ TwigKey :tag |card-count
                                                            (:some v)
                                                              match v
                                                                (:number n) (Result :ok n)
                                                                _ $ Result :err "|BoardBrief :card-count"
                                                            (:none) (Result :err "|BoardBrief missing :card-count")
                                                        match bid
                                                          (:err e) (Result :err e)
                                                          (:ok id-v)
                                                            match btitle
                                                              (:err e) (Result :err e)
                                                              (:ok t-v)
                                                                match bcnt
                                                                  (:err e) (Result :err e)
                                                                  (:ok c-v)
                                                                    Result :ok $ .assoc m bk $ app.feature.kanban.schema/BoardBrief :id id-v :title t-v :card-count c-v
                                                    _ $ Result :err "|BoardBrief must be map"
                                                _ $ Result :err "|BoardBrief key must be string"
                                    _ $ Result :err "|LobbyView :boards must be map"
                              online-res $ match
                                twig-map-find entries $ TwigKey :tag |online
                                (:none)
                                  Result :ok $ assert-type ({}) (Map String String)
                                (:some ov)
                                  match ov
                                    (:map oentries)
                                      let
                                          init $ Result :ok $ assert-type ({}) (Map String String)
                                        foldl oentries init $ fn (acc entry)
                                          fn-type $ Fn
                                            Result (Map String String) String
                                            , TwigEntry $ ->
                                              Result (Map String String) String
                                          match acc
                                            (:err e) (Result :err e)
                                            (:ok m)
                                              match (:key entry)
                                                (:string ok)
                                                  match (:val entry)
                                                    (:string ov-s)
                                                      Result :ok $ .assoc m ok ov-s
                                                    _ $ Result :err "|Online value must be string"
                                                _ $ Result :err "|Online key must be string"
                                    _ $ Result :err "|LobbyView :online must be map"
                            match boards-res
                              (:err e) (Result :err e)
                              (:ok bs)
                                match online-res
                                  (:err e) (Result :err e)
                                  (:ok on)
                                    Result :ok $ PartitionView :lobby $ app.feature.kanban.schema/LobbyView :boards bs :online on
                          |board $ let
                              id-res $ match
                                twig-map-find entries $ TwigKey :tag |id
                                (:some v)
                                  match v
                                    (:string s) (Result :ok s)
                                    _ $ Result :err "|Board :id"
                                (:none) (Result :err "|Board missing :id")
                              title-res $ match
                                twig-map-find entries $ TwigKey :tag |title
                                (:some v)
                                  match v
                                    (:string s) (Result :ok s)
                                    _ $ Result :err "|Board :title"
                                (:none) (Result :err "|Board missing :title")
                              cat-res $ match
                                twig-map-find entries $ TwigKey :tag |created-at
                                (:some v)
                                  match v
                                    (:number n) (Result :ok n)
                                    _ $ Result :err "|Board :created-at"
                                (:none) (Result :err "|Board missing :created-at")
                              cols-res $ match
                                twig-map-find entries $ TwigKey :tag |columns
                                (:none)
                                  Result :ok $ assert-type ({}) (Map String app.feature.kanban.schema/Column)
                                (:some cv)
                                  match cv
                                    (:map centries)
                                      let
                                          init $ Result :ok $ assert-type ({}) (Map String app.feature.kanban.schema/Column)
                                        foldl centries init $ fn (acc entry)
                                          fn-type $ Fn
                                            Result (Map String app.feature.kanban.schema/Column) String
                                            , TwigEntry $ ->
                                              Result (Map String app.feature.kanban.schema/Column) String
                                          match acc
                                            (:err e) (Result :err e)
                                            (:ok m)
                                              match (:key entry)
                                                (:string ck)
                                                  match (:val entry)
                                                    (:map cf)
                                                      let
                                                          cid $ match
                                                            twig-map-find cf $ TwigKey :tag |id
                                                            (:some v)
                                                              match v
                                                                (:string s) (Result :ok s)
                                                                _ $ Result :err "|Column :id"
                                                            (:none) (Result :err "|Column missing :id")
                                                          ctitle $ match
                                                            twig-map-find cf $ TwigKey :tag |title
                                                            (:some v)
                                                              match v
                                                                (:string s) (Result :ok s)
                                                                _ $ Result :err "|Column :title"
                                                            (:none) (Result :err "|Column missing :title")
                                                          crank $ match
                                                            twig-map-find cf $ TwigKey :tag |rank
                                                            (:some v)
                                                              match v
                                                                (:number n) (Result :ok n)
                                                                _ $ Result :err "|Column :rank"
                                                            (:none) (Result :err "|Column missing :rank")
                                                        match cid
                                                          (:err e) (Result :err e)
                                                          (:ok id-v)
                                                            match ctitle
                                                              (:err e) (Result :err e)
                                                              (:ok t-v)
                                                                match crank
                                                                  (:err e) (Result :err e)
                                                                  (:ok r-v)
                                                                    Result :ok $ .assoc m ck $ app.feature.kanban.schema/Column :id id-v :title t-v :rank r-v
                                                    _ $ Result :err "|Column must be map"
                                                _ $ Result :err "|Column key must be string"
                                    _ $ Result :err "|Board :columns must be map"
                              cards-res $ match
                                twig-map-find entries $ TwigKey :tag |cards
                                (:none)
                                  Result :ok $ assert-type ({}) (Map String app.feature.kanban.schema/Card)
                                (:some cv)
                                  match cv
                                    (:map centries)
                                      let
                                          init $ Result :ok $ assert-type ({}) (Map String app.feature.kanban.schema/Card)
                                        foldl centries init $ fn (acc entry)
                                          fn-type $ Fn
                                            Result (Map String app.feature.kanban.schema/Card) String
                                            , TwigEntry $ ->
                                              Result (Map String app.feature.kanban.schema/Card) String
                                          match acc
                                            (:err e) (Result :err e)
                                            (:ok m)
                                              match (:key entry)
                                                (:string ck)
                                                  match (:val entry)
                                                    (:map cf)
                                                      let
                                                          cid $ match
                                                            twig-map-find cf $ TwigKey :tag |id
                                                            (:some v)
                                                              match v
                                                                (:string s) (Result :ok s)
                                                                _ $ Result :err "|Card :id"
                                                            (:none) (Result :err "|Card missing :id")
                                                          ccol $ match
                                                            twig-map-find cf $ TwigKey :tag |column-id
                                                            (:some v)
                                                              match v
                                                                (:string s) (Result :ok s)
                                                                _ $ Result :err "|Card :column-id"
                                                            (:none) (Result :err "|Card missing :column-id")
                                                          crank $ match
                                                            twig-map-find cf $ TwigKey :tag |rank
                                                            (:some v)
                                                              match v
                                                                (:number n) (Result :ok n)
                                                                _ $ Result :err "|Card :rank"
                                                            (:none) (Result :err "|Card missing :rank")
                                                          ctitle $ match
                                                            twig-map-find cf $ TwigKey :tag |title
                                                            (:some v)
                                                              match v
                                                                (:string s) (Result :ok s)
                                                                _ $ Result :err "|Card :title"
                                                            (:none) (Result :err "|Card missing :title")
                                                          cdrev $ match
                                                            twig-map-find cf $ TwigKey :tag |detail-rev
                                                            (:some v)
                                                              match v
                                                                (:number n) (Result :ok n)
                                                                _ $ Result :err "|Card :detail-rev"
                                                            (:none) (Result :err "|Card missing :detail-rev")
                                                          cuat $ match
                                                            twig-map-find cf $ TwigKey :tag |updated-at
                                                            (:some v)
                                                              match v
                                                                (:number n) (Result :ok n)
                                                                _ $ Result :err "|Card :updated-at"
                                                            (:none) (Result :err "|Card missing :updated-at")
                                                          cuby $ match
                                                            twig-map-find cf $ TwigKey :tag |updated-by
                                                            (:some v)
                                                              match v
                                                                (:string s) (Result :ok s)
                                                                _ $ Result :err "|Card :updated-by"
                                                            (:none) (Result :err "|Card missing :updated-by")
                                                        match cid
                                                          (:err e) (Result :err e)
                                                          (:ok id-v)
                                                            match ccol
                                                              (:err e) (Result :err e)
                                                              (:ok col-v)
                                                                match crank
                                                                  (:err e) (Result :err e)
                                                                  (:ok r-v)
                                                                    match ctitle
                                                                      (:err e) (Result :err e)
                                                                      (:ok t-v)
                                                                        match cdrev
                                                                          (:err e) (Result :err e)
                                                                          (:ok d-v)
                                                                            match cuat
                                                                              (:err e) (Result :err e)
                                                                              (:ok uat-v)
                                                                                match cuby
                                                                                  (:err e) (Result :err e)
                                                                                  (:ok uby-v)
                                                                                    Result :ok $ .assoc m ck $ app.feature.kanban.schema/Card :id id-v :column-id col-v :rank r-v :title t-v :detail-rev d-v :updated-at uat-v :updated-by uby-v
                                                    _ $ Result :err "|Card must be map"
                                                _ $ Result :err "|Card key must be string"
                                    _ $ Result :err "|Board :cards must be map"
                            match id-res
                              (:err e) (Result :err e)
                              (:ok id-v)
                                match title-res
                                  (:err e) (Result :err e)
                                  (:ok t-v)
                                    match cat-res
                                      (:err e) (Result :err e)
                                      (:ok cat-v)
                                        match cols-res
                                          (:err e) (Result :err e)
                                          (:ok cols-v)
                                            match cards-res
                                              (:err e) (Result :err e)
                                              (:ok cards-v)
                                                Result :ok $ PartitionView :board $ app.feature.kanban.schema/Board :id id-v :title t-v :created-at cat-v :columns cols-v :cards cards-v
                          |user $ let
                              id-res $ match
                                twig-map-find entries $ TwigKey :tag |id
                                (:some v)
                                  match v
                                    (:string s) (Result :ok s)
                                    _ $ Result :err "|UserHotView :id"
                                (:none) (Result :err "|UserHotView missing :id")
                              name-res $ match
                                twig-map-find entries $ TwigKey :tag |name
                                (:some v)
                                  match v
                                    (:string s) (Result :ok s)
                                    _ $ Result :err "|UserHotView :name"
                                (:none) (Result :err "|UserHotView missing :name")
                              settings-res $ match
                                twig-map-find entries $ TwigKey :tag |settings
                                (:some v)
                                  match v
                                    (:map sf)
                                      let
                                          comp-res $ match
                                            twig-map-find sf $ TwigKey :tag |compact?
                                            (:some fv)
                                              match fv
                                                (:bool b) (Result :ok b)
                                                _ $ Result :err "|UserSettings :compact?"
                                            (:none) (Result :err "|UserSettings missing :compact?")
                                          acc-res $ match
                                            twig-map-find sf $ TwigKey :tag |accent
                                            (:some fv)
                                              match fv
                                                (:string s) (Result :ok s)
                                                _ $ Result :err "|UserSettings :accent"
                                            (:none) (Result :err "|UserSettings missing :accent")
                                        match comp-res
                                          (:err e) (Result :err e)
                                          (:ok c-v)
                                            match acc-res
                                              (:err e) (Result :err e)
                                              (:ok a-v)
                                                Result :ok $ app.feature.kanban.schema/UserSettings :compact? c-v :accent a-v
                                    _ $ Result :err "|UserHotView :settings must be map"
                                (:none) (Result :err "|UserHotView missing :settings")
                              hrev-res $ match
                                twig-map-find entries $ TwigKey :tag |history-rev
                                (:some v)
                                  match v
                                    (:number n) (Result :ok n)
                                    _ $ Result :err "|UserHotView :history-rev"
                                (:none) (Result :err "|UserHotView missing :history-rev")
                            match id-res
                              (:err e) (Result :err e)
                              (:ok id-v)
                                match name-res
                                  (:err e) (Result :err e)
                                  (:ok n-v)
                                    match settings-res
                                      (:err e) (Result :err e)
                                      (:ok s-v)
                                        match hrev-res
                                          (:err e) (Result :err e)
                                          (:ok h-v)
                                            Result :ok $ PartitionView :user $ app.feature.kanban.schema/UserHotView :id id-v :name n-v :settings s-v :history-rev h-v
                          _ $ Result :err $ str "|Unknown PartitionView kind: " k
                      _ $ Result :err "|PartitionView :kind must be tag"
              _ $ Result :err "|PartitionView must be a map"
          :examples $ []
          :schema $ quote $ Fn TwigVal
            -> $ Result PartitionView String
        'twig-val->router-view $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-val->router-view (v)
            match v
              (:map entries)
                let
                    name-res $ match
                      twig-map-find entries $ TwigKey :tag |name
                      (:some val)
                        match val
                          (:tag t)
                            Result :ok $ to-tag t
                          _ $ Result :err "|RouterView :name must be tag"
                      (:none) (Result :err "|RouterView missing :name")
                    target-res $ match
                      twig-map-find entries $ TwigKey :tag |target
                      (:none) (Result :ok None)
                      (:some val)
                        match val
                          (:nil) (Result :ok None)
                          (:string s)
                            Result :ok $ Some s
                          _ $ Result :err "|RouterView :target must be string or nil"
                    data-res $ match
                      twig-map-find entries $ TwigKey :tag |data
                      (:none) (Result :ok None)
                      (:some val)
                        match val
                          (:nil) (Result :ok None)
                          (:map mentries)
                            let
                                init $ Result :ok $ assert-type ({})
                                  Map Number $ Option String
                                mres $ foldl mentries init $ fn (acc entry)
                                  fn-type $ Fn
                                    Result
                                      Map Number $ Option String
                                      , String
                                    , TwigEntry $ ->
                                      Result
                                        Map Number $ Option String
                                        , String
                                  match acc
                                    (:err e) (Result :err e)
                                    (:ok m)
                                      match (:key entry)
                                        (:number sid)
                                          match (:val entry)
                                            (:nil)
                                              Result :ok $ .assoc m sid None
                                            (:string s)
                                              Result :ok $ .assoc m sid $ Some s
                                            _ $ Result :err "|RouterView :data member must be string or nil"
                                        _ $ Result :err "|RouterView :data key must be number"
                              match mres
                                (:err e) (Result :err e)
                                (:ok m)
                                  Result :ok $ Some m
                          _ $ Result :err "|RouterView :data must be map or nil"
                    child-res $ match
                      twig-map-find entries $ TwigKey :tag |router
                      (:none) (Result :ok None)
                      (:some val)
                        match val
                          (:nil) (Result :ok None)
                          _ $ .map (twig-val->router-view val)
                            fn (child)
                              fn-type $ Fn RouterView $ -> (Option RouterView)
                              Some child
                  match name-res
                    (:err e) (Result :err e)
                    (:ok name)
                      match target-res
                        (:err e) (Result :err e)
                        (:ok target)
                          match data-res
                            (:err e) (Result :err e)
                            (:ok data)
                              match child-res
                                (:err e) (Result :err e)
                                (:ok child)
                                  Result :ok $ RouterView :name name :target target :data data :router child
              _ $ Result :err "|RouterView must be a map"
          :examples $ []
          :schema $ quote $ Fn TwigVal
            -> $ Result RouterView String
        'twig-val->session-view $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-val->session-view (v)
            match v
              (:map entries)
                let
                    user-id-res $ match
                      twig-map-find entries $ TwigKey :tag |user-id
                      (:none) (Result :ok None)
                      (:some val)
                        match val
                          (:nil) (Result :ok None)
                          (:string s)
                            Result :ok $ Some s
                          _ $ Result :err "|SessionView :user-id must be string or nil"
                    id-res $ match
                      twig-map-find entries $ TwigKey :tag |id
                      (:none) (Result :ok None)
                      (:some val)
                        match val
                          (:nil) (Result :ok None)
                          (:number n)
                            Result :ok $ Some n
                          _ $ Result :err "|SessionView :id must be number or nil"
                    nick-res $ match
                      twig-map-find entries $ TwigKey :tag |nickname
                      (:none) (Result :ok None)
                      (:some val)
                        match val
                          (:nil) (Result :ok None)
                          (:string s)
                            Result :ok $ Some s
                          _ $ Result :err "|SessionView :nickname must be string or nil"
                    router-res $ match
                      twig-map-find entries $ TwigKey :tag |router
                      (:some val) (twig-val->router-view val)
                      (:none) (Result :err "|SessionView missing :router")
                    msgs-res $ match
                      twig-map-find entries $ TwigKey :tag |messages
                      (:none)
                        Result :ok $ assert-type ({}) (Map String MessageView)
                      (:some val)
                        match val
                          (:map mentries)
                            let
                                init $ Result :ok $ assert-type ({}) (Map String MessageView)
                              foldl mentries init $ fn (acc entry)
                                fn-type $ Fn
                                  Result (Map String MessageView) String
                                  , TwigEntry $ ->
                                    Result (Map String MessageView) String
                                match acc
                                  (:err e) (Result :err e)
                                  (:ok m)
                                    match (:key entry)
                                      (:string k)
                                        match (:val entry)
                                          (:map fields)
                                            let
                                                mid $ match
                                                  twig-map-find fields $ TwigKey :tag |id
                                                  (:some fv)
                                                    match fv
                                                      (:string s) (Result :ok s)
                                                      _ $ Result :err "|MessageView :id must be string"
                                                  (:none) (Result :err "|MessageView missing :id")
                                                mtext $ match
                                                  twig-map-find fields $ TwigKey :tag |text
                                                  (:some fv)
                                                    match fv
                                                      (:string s) (Result :ok s)
                                                      _ $ Result :err "|MessageView :text must be string"
                                                  (:none) (Result :err "|MessageView missing :text")
                                              match mid
                                                (:err e) (Result :err e)
                                                (:ok id-val)
                                                  match mtext
                                                    (:err e) (Result :err e)
                                                    (:ok text-val)
                                                      Result :ok $ .assoc m k $ MessageView :id id-val :text text-val
                                          _ $ Result :err "|MessageView entry must be map"
                                      _ $ Result :err "|MessageView key must be string"
                          _ $ Result :err "|SessionView :messages must be map"
                  match user-id-res
                    (:err e) (Result :err e)
                    (:ok uid)
                      match id-res
                        (:err e) (Result :err e)
                        (:ok id)
                          match nick-res
                            (:err e) (Result :err e)
                            (:ok nick)
                              match router-res
                                (:err e) (Result :err e)
                                (:ok r)
                                  match msgs-res
                                    (:err e) (Result :err e)
                                    (:ok msgs)
                                      Result :ok $ SessionView :user-id uid :id id :nickname nick :router r :messages msgs
              _ $ Result :err "|SessionView must be a map"
          :examples $ []
          :schema $ quote $ Fn TwigVal
            -> $ Result SessionView String
        'twig-val->store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-val->store (v)
            match v
              (:map entries)
                let
                    logged-res $ match
                      twig-map-find entries $ TwigKey :tag |logged-in?
                      (:some fv)
                        match fv
                          (:bool b) (Result :ok b)
                          _ $ Result :err "|Store :logged-in? must be bool"
                      (:none) (Result :err "|Store missing :logged-in?")
                    session-res $ match
                      twig-map-find entries $ TwigKey :tag |session
                      (:some fv) (twig-val->session-view fv)
                      (:none) (Result :err "|Store missing :session")
                    reel-res $ match
                      twig-map-find entries $ TwigKey :tag |reel-length
                      (:some fv)
                        match fv
                          (:number n) (Result :ok n)
                          _ $ Result :err "|Store :reel-length must be number"
                      (:none) (Result :err "|Store missing :reel-length")
                    att-res $ match
                      twig-map-find entries $ TwigKey :tag |attached
                      (:some fv)
                        match fv
                          (:map aentries)
                            let
                                atype $ match
                                  twig-map-find aentries $ TwigKey :tag |type
                                  (:some tv)
                                    match tv
                                      (:tag t)
                                        Result :ok $ to-tag t
                                      _ $ Result :err "|AttachedView :type must be tag"
                                  (:none) (Result :err "|AttachedView missing :type")
                                acontent $ match
                                  twig-map-find aentries $ TwigKey :tag |content
                                  (:some cv)
                                    match cv
                                      (:string s) (Result :ok s)
                                      _ $ Result :err "|AttachedView :content must be string"
                                  (:none) (Result :err "|AttachedView missing :content")
                              match atype
                                (:err e) (Result :err e)
                                (:ok t)
                                  match acontent
                                    (:err e) (Result :err e)
                                    (:ok c)
                                      Result :ok $ AttachedView :type t :content c
                          _ $ Result :err "|Store :attached must be map"
                      (:none) (Result :err "|Store missing :attached")
                    user-res $ match
                      twig-map-find entries $ TwigKey :tag |user
                      (:none) (Result :ok None)
                      (:some fv)
                        match fv
                          (:nil) (Result :ok None)
                          (:map uentries)
                            let
                                uname $ match
                                  twig-map-find uentries $ TwigKey :tag |name
                                  (:some uv)
                                    match uv
                                      (:string s) (Result :ok s)
                                      _ $ Result :err "|UserView :name must be string"
                                  (:none) (Result :err "|UserView missing :name")
                                uid $ match
                                  twig-map-find uentries $ TwigKey :tag |id
                                  (:some uv)
                                    match uv
                                      (:string s) (Result :ok s)
                                      _ $ Result :err "|UserView :id must be string"
                                  (:none) (Result :err "|UserView missing :id")
                                unick $ match
                                  twig-map-find uentries $ TwigKey :tag |nickname
                                  (:none) (Result :ok None)
                                  (:some uv)
                                    match uv
                                      (:nil) (Result :ok None)
                                      (:string s)
                                        Result :ok $ Some s
                                      _ $ Result :err "|UserView :nickname must be string or nil"
                                uav $ match
                                  twig-map-find uentries $ TwigKey :tag |avatar
                                  (:none) (Result :ok None)
                                  (:some uv)
                                    match uv
                                      (:nil) (Result :ok None)
                                      (:string s)
                                        Result :ok $ Some s
                                      _ $ Result :err "|UserView :avatar must be string or nil"
                              match uname
                                (:err e) (Result :err e)
                                (:ok n-val)
                                  match uid
                                    (:err e) (Result :err e)
                                    (:ok i-val)
                                      match unick
                                        (:err e) (Result :err e)
                                        (:ok nick-val)
                                          match uav
                                            (:err e) (Result :err e)
                                            (:ok av-val)
                                              Result :ok $ Some $ UserView :name n-val :id i-val :nickname nick-val :avatar av-val
                          _ $ Result :err "|Store :user must be map or nil"
                    router-res $ match
                      twig-map-find entries $ TwigKey :tag |router
                      (:some fv) (twig-val->router-view fv)
                      (:none) (Result :err "|Store missing :router")
                    count-res $ match
                      twig-map-find entries $ TwigKey :tag |count
                      (:some fv)
                        match fv
                          (:number n) (Result :ok n)
                          _ $ Result :err "|Store :count must be number"
                      (:none) (Result :err "|Store missing :count")
                    color-res $ match
                      twig-map-find entries $ TwigKey :tag |color
                      (:some fv)
                        match fv
                          (:string s) (Result :ok s)
                          _ $ Result :err "|Store :color must be string"
                      (:none) (Result :err "|Store missing :color")
                  match logged-res
                    (:err e) (Result :err e)
                    (:ok logged)
                      match session-res
                        (:err e) (Result :err e)
                        (:ok sess)
                          match reel-res
                            (:err e) (Result :err e)
                            (:ok rl)
                              match att-res
                                (:err e) (Result :err e)
                                (:ok att)
                                  match user-res
                                    (:err e) (Result :err e)
                                    (:ok u)
                                      match router-res
                                        (:err e) (Result :err e)
                                        (:ok r)
                                          match count-res
                                            (:err e) (Result :err e)
                                            (:ok cnt)
                                              match color-res
                                                (:err e) (Result :err e)
                                                (:ok col)
                                                  Result :ok $ Store :logged-in? logged :session sess :reel-length rl :attached att :user u :router r :count cnt :color col
              _ $ Result :err "|Store must be a map"
          :examples $ []
          :schema $ quote $ Fn TwigVal
            -> $ Result Store String
        'user $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def user
            User :name || :id || :nickname None :avatar None :password ||
          :examples $ []
          :schema $ quote User
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.schema
          :require
            cumulo-reel.partition :refer $ struct-tree-input
            recollect.edn-diff :refer $ TwigVal TwigKey TwigEntry TwigChange twig-entry-tag twig-entry-str twig-entry-num twig-map-find twig-opt-str
    'app.server $ %{} 'FileEntry
      :defs $ {}
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            let
                port $ resolve-port
              run-server! port
              println $ str "|Server started on port:" port
            ; "|Initialize lazy definitions before starting background callbacks."
            identity @*reader-reel
            set-interval! 5000 $ fn () $ sweep-idle-clients!
            set-interval! 600000 $ fn () $ persist-db!
            on-control-c on-exit!
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () (println "|Code updated..")
            if (not config/dev?) (raise "|reloading only happens in dev mode")
            invalidate-sync-caches!
            mark-all-partitions-dirty!
            reset! *reel $ refresh-domain-reel @*reel @*initial-db updater-from-reel
            render-loop!
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
      :ns $ %{} 'NsEntry
        :doc "|Server entry (wiring): main!/reload!. Runtime lives in app.sync.server; business hooks in app.hooks.server."
        :code $ quote $ ns app.server
          :require (app.schema :as schema)
            app.schema :refer $ Op
            app.updater :refer $ updater
            cumulo-reel.core :refer $ reel-reducer refresh-reel reel-schema
            app.config :as config
            app.twig.container :refer $ twig-container twig-shared
            recollect.diff :refer $ diff-twig-budgeted DiffBudget DiffStats
            wss.core :refer $ wss-serve! wss-send!
            app.$meta :refer $ calcit-dirname
            calcit.std.fs :refer $ path-exists? check-write-file!
            calcit.std.date :refer $ Date get-time! get-timestamp extract-time
            calcit.std.path :refer $ join-path
            recollect.memo :refer $ begin-twig-frame! finish-twig-frame!
            cumulo-reel.partition :refer $ PartitionState PartitionProgress advance-partition new-partition connection-actions mark-partition-sent ack-partition-progress release-partition-send
            app.feature.kanban.twig :refer $ project-partition session-partitions affected-partitions
            app.feature.kanban.updater :refer $ kanban-effects apply-cold-effects history-page card-detail-reply session-user-id
            app.sync.server :refer $ *initial-db *reader-reel *reel invalidate-sync-caches! mark-all-partitions-dirty! on-exit! persist-db! refresh-domain-reel render-loop! resolve-port run-server! sweep-idle-clients! updater-from-reel
            calcit.std.time :refer $ set-timeout! set-interval!
    'app.sync.client $ %{} 'FileEntry
      :defs $ {}
        '*activity-cleanup $ %{} 'CodeEntry
          :doc "|Cleanup capability for Calcium application-level browser activity signals."
          :code $ quote $ defref *activity-cleanup None
          :examples $ []
          :schema $ quote $ Ref
            Option $ Fn $ -> Unit
        '*connected? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *connected? false
          :examples $ []
          :schema $ quote $ Ref Bool
        '*on-render! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *on-render! None
          :examples $ []
          :schema $ quote $ Ref
            Option $ Fn (-> Unit) (:features :io :state)
        '*partitions $ %{} 'CodeEntry
          :doc "|Validated partition caches keyed by partition; each slot is replaced only by a complete snapshot or atomic delta chain."
          :code $ quote $ defref *partitions
            assert-type ({})
              Map schema/PartitionKey $ PartitionSlot schema/PartitionView
          :examples $ []
          :schema $ quote $ Ref
            Map schema/PartitionKey $ PartitionSlot schema/PartitionView
        '*states $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *states
            {} $ :states $ {}
              :cursor $ []
          :examples $ []
          :schema $ quote $ Ref (Map Tag respo.schema/StateValue)
        '*store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *store (ClientState :loading)
          :examples $ []
          :schema $ quote $ Ref ClientState
        '*sync-revision $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *sync-revision 0
          :examples $ []
          :schema $ quote $ Ref Number
        '*ws-client $ %{} 'CodeEntry
          :doc "|Current nominal ws-edn client, retained across browser recovery events."
          :code $ quote $ defref *ws-client None
          :examples $ []
          :schema $ quote $ Ref (Option ws-edn.client/WsClient)
        'ClientPatchError $ %{} 'CodeEntry
          :doc "|Client-side reason for rejecting a revisioned patch before requesting a full snapshot."
          :code $ quote $ defenum ClientPatchError (:revision-mismatch Number Number) (:invalid-patch recollect.edn-diff/TwigPatchError) (:invalid-result String)
          :examples $ []
          :schema $ quote EnumDef
        'ClientState $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ClientState (:loading) (:offline) (:ready app.schema/Store)
          :examples $ []
          :schema $ quote EnumDef
        'ack-sync! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn ack-sync! (revision)
            ws-send! $ schema/ClientMessage :sync/ack revision
          :examples $ []
          :schema $ quote $ Fn Number (-> Unit) (:features :js-ffi :state)
        'apply-partition-message! $ %{} 'CodeEntry
          :doc "|Apply partition envelopes: snapshots replace the slot, delta chains apply atomically or trigger a partition resync, drops clear caches (dropping the user partition clears private cold data)."
          :code $ quote $ defn apply-partition-message! (message)
            match message
              (:part/snapshot key epoch revision view)
                do
                  swap! *partitions assoc key $ PartitionSlot :epoch epoch :revision revision :view view
                  ws-send! $ schema/ClientMessage :part/ack key epoch revision
                  hooks/after-partition-update! key @*partitions
              (:part/patch key epoch deltas)
                match (get @*partitions key)
                  (:none)
                    ws-send! $ schema/ClientMessage :part/resync key
                  (:some slot)
                    let
                        twig-slot $ PartitionSlot :epoch (:epoch slot) :revision (:revision slot) :view $ schema/partition-view->twig-val (:view slot)
                      match (apply-partition-deltas twig-slot epoch deltas schema/twig-val->partition-view)
                        (:ok next-slot)
                          do (swap! *partitions assoc key next-slot)
                            ws-send! $ schema/ClientMessage :part/ack key epoch $ :revision next-slot
                            hooks/after-partition-update! key @*partitions
                        (:err detail)
                          do
                            js/console.warn |Partition-resync (str key) detail
                            swap! *partitions dissoc key
                            ws-send! $ schema/ClientMessage :part/resync key
              (:part/drop key)
                do (swap! *partitions dissoc key) (hooks/on-partition-drop! key)
              _ &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/ServerMessage (-> Unit) (:features :js-ffi :state)
        'apply-server-patch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn apply-server-patch! (base-revision revision changes)
            match @*store
              (:ready store)
                match (validate-store-patch store @*sync-revision base-revision changes)
                  (:ok next-store)
                    do
                      reset! *store $ ClientState :ready next-store
                      reset! *sync-revision revision
                      ack-sync! revision
                  (:err error)
                    do
                      match error
                        (:revision-mismatch expected actual) (js/console.warn |Sync-revision-mismatch expected actual)
                        (:invalid-patch patch-error)
                          js/console.error |Failed-to-apply-server-patch $ twig-patch-error-message patch-error
                        (:invalid-result detail) (js/console.error |Invalid-patched-store detail)
                      request-snapshot!
              (:loading) (request-snapshot!)
              (:offline) (request-snapshot!)
          :examples $ []
          :schema $ quote $ Fn Number Number (List TwigChange) (-> Unit) (:features :js-ffi :state)
        'cleanup-activity-lifecycle! $ %{} 'CodeEntry
          :doc "|Run and clear the current application activity cleanup capability."
          :code $ quote $ defn cleanup-activity-lifecycle! ()
            match @*activity-cleanup
              (:some cleanup) (cleanup)
              (:none) &unit
            reset! *activity-cleanup None
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'connect! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect! ()
            let
                url $ connection-url
              reset! *store $ ClientState :loading
              let
                  proto-router $ schema/RouterView :name :home :target None :data None :router None
                  proto-session $ schema/SessionView :user-id None :id None :nickname None :router proto-router :messages $ {}
                  proto-attached $ schema/AttachedView :type :msg :content |
                  proto-store $ schema/Store :logged-in? false :session proto-session :reel-length 0 :attached proto-attached :user None :router proto-router :count 0 :color |
                  mapper $ .merge
                    {}
                      :Option $ any:box $ assert-type None (Option Unit)
                      :Store $ any:box proto-store
                      :SessionView $ any:box proto-session
                      :RouterView $ any:box proto-router
                      :AttachedView $ any:box proto-attached
                      :UserView $ any:box $ schema/UserView :name | :id | :nickname None :avatar None
                      :MessageView $ any:box $ schema/MessageView :id | :text |
                      :ServerMessage $ any:box $ schema/ServerMessage :effect/pong
                      :TwigChange $ any:box $ TwigChange :vec-drop 0
                      :TwigKey $ any:box $ TwigKey :tag |
                      :TwigVal $ any:box $ TwigVal :nil
                      :TwigEntry $ any:box $ TwigEntry :key (TwigKey :tag |) :val (TwigVal :nil)
                      :PartitionDelta $ any:box $ cumulo-reel.partition/PartitionDelta :base 0 :revision 0 :changes ([])
                      :PartitionView $ any:box $ schema/PartitionView :missing
                      :PartitionKey $ any:box $ schema/PartitionKey :lobby
                    , hooks/class-mapper
                  on-open $ fn (event) (reset! *connected? true) (request-snapshot!) (send-activity!) (simulate-login!) &unit
                  on-close $ fn (event) (reset! *connected? false)
                    reset! *store $ ClientState :offline
                    console-error! "|Lost connection!"
                    , &unit
                reset! *ws-client $ Some $ ws-edn.client/ws-connect-typed! url
                  ws-edn.client/ClientConfig :retry-base-ms None :retry-max-ms None :retry-jitter None :heartbeat-timeout-ms (Some 75000) :class-mapper mapper
                  ws-edn.client/ClientCallbacks :on-open (Some on-open) :on-close (Some on-close) :on-error None :on-data $ Some on-server-data
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'connection-url $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connection-url ()
            let
                location $ browser/location-host
                parse-url $ js-cast url-parse $ Fn String Bool (-> JsObject) (:features :js-ffi)
                parsed $ parse-url (location :href) true
                query $ contract/object-field "|parsed connection URL" parsed |query
                host $ match
                  js-nullish->option $ contract/object-field "|connection query" query |host
                  (:none) (location :hostname)
                  (:some value) (contract/expect-string "|connection host" value)
                port $ match
                  js-nullish->option $ contract/object-field "|connection query" query |port
                  (:none)
                    match
                      .unwrap $ get config/site :port
                      (Number number-port) (str number-port)
                      (String string-port) string-port
                  (:some value) (contract/expect-string "|connection port" value)
              str |ws:// host |: port
          :examples $ []
          :schema $ quote $ Fn (-> String) (:features :js-ffi)
        'dispatch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch! (op)
            when
              and config/dev? $ match op
                (:states _ _) false
                _ true
              println |Dispatch op
            match op
              (:states cursor s)
                do
                  reset! *states $ update-states @*states cursor s
                  notify-render!
              (:effect/connect) (connect!)
              _ $ if (hooks/dispatch-client! op) (notify-render!)
                ws-send! $ schema/ClientMessage :dispatch op
            , &unit
          :examples $ []
          :schema $ quote $ Fn Op (-> Unit) (:features :io :state)
        'dispatch-from-respo! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch-from-respo! (raw-op)
            match (schema/decode-operation raw-op)
              (:ok op) (dispatch! op)
              (:err error)
                raise $ str |Invalid-UI-operation: error
            , &unit
          :examples $ []
          :schema $ quote $ Fn Input (-> Unit) (:generics Input) (:features :io :state)
        'install-activity-lifecycle! $ %{} 'CodeEntry
          :doc "|Install one cleanup-backed application activity watcher without duplicating ws-edn reconnect ownership."
          :code $ quote $ defn install-activity-lifecycle! () (cleanup-activity-lifecycle!)
            let
                cleanup $ watch-browser-lifecycle!
                  fn (signal)
                    cond
                        = signal :visible
                        when @*connected? $ send-activity!
                      (= signal :hidden)
                        when @*connected? $ send-activity!
                      (= signal :heartbeat)
                        when @*connected? $ ws-send! $ schema/ClientMessage :sync/heartbeat @*sync-revision
                      true &unit
                    , &unit
                  Some 30000
              reset! *activity-cleanup $ Some cleanup
              , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :js-ffi :state)
        'mount-target $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def mount-target (query-mount-target)
          :examples $ []
          :schema $ quote $ Option respo.dom/DomElement
        'notify-render! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn notify-render! ()
            match @*on-render!
              (:some cb) (cb)
              (:none) &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-server-data $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-server-data (data)
            match (schema/decode-server-message data)
              (:ok message)
                match message
                  (:snapshot revision store)
                    do
                      reset! *store $ ClientState :ready store
                      reset! *sync-revision revision
                      ack-sync! revision
                  (:patch base-revision revision changes)
                    do
                      when config/dev? $ js/console.log |Changes changes
                      apply-server-patch! base-revision revision changes
                  (:effect/pong) &unit
                  (:part/snapshot _key _epoch _revision _view) (apply-partition-message! message)
                  (:part/patch _key _epoch _deltas) (apply-partition-message! message)
                  (:part/drop _key) (apply-partition-message! message)
                  (:query/reply request-id reply) (hooks/on-query-reply! request-id reply)
              (:err error) (eprintln "|Invalid server message:" error)
          :examples $ []
          :schema $ quote $ Fn Input (-> Unit) (:generics Input) (:features :io :js-ffi :state)
        'query-mount-target $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn query-mount-target ()
            match (browser/query-selector |.app)
              (:none) None
              (:some host-element)
                Some $ narrow-element host-element
          :examples $ []
          :schema $ quote $ Fn
            -> $ Option respo.dom/DomElement
            :features :js-ffi
        'request-snapshot! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn request-snapshot! ()
            ws-send! $ schema/ClientMessage :sync/resume @*sync-revision
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'send-activity! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn send-activity! ()
            if (page-visible?)
              ws-send! $ schema/ClientMessage :sync/active @*sync-revision
              ws-send! $ schema/ClientMessage :sync/idle @*sync-revision
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'simulate-login! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn simulate-login! ()
            match (stored-login)
              (:some pair)
                do (println "|Found storage.")
                  dispatch! $ app.schema/Op :user/log-in
                    .unwrap $ nth pair 0
                    .unwrap $ nth pair 1
              (:none) (println "|Found no storage.")
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'stored-login $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn stored-login ()
            let
                storage $ browser/window-local-storage
                key $ decode-map-as
                  .unwrap $ get config/site :storage-key
                  , 'String
              match
                js-nullish->option $ storage .get-item key
                (:none) None
                (:some raw)
                  Some $ parse-cirru-edn-as raw $ List String
          :examples $ []
          :schema $ quote $ Fn
            -> $ Option $ List String
            :features :js-ffi
        'validate-server-patch $ %{} 'CodeEntry
          :doc "|Validate base revision and apply one patch batch without mutating client state."
          :code $ quote $ defn validate-server-patch (store local-revision base-revision changes decode-result)
            if (= base-revision local-revision)
              match (try-patch-twig-val store changes)
                (:ok next-store)
                  match (decode-result next-store)
                    (:ok validated) (Result :ok validated)
                    (:err detail)
                      Result :err $ ClientPatchError :invalid-result detail
                (:err error)
                  Result :err $ ClientPatchError :invalid-patch error
              Result :err $ ClientPatchError :revision-mismatch base-revision local-revision
          :examples $ []
          :schema $ quote $ Fn TwigVal Number Number (List TwigChange)
            Fn TwigVal $ -> $ Result T String
            -> $ Result T ClientPatchError
            :generics T
          :tests $ []
            %{} 'TestEntry (:name |accepts-valid-revisioned-patch)
              :code $ quote $ let
                  decode-result $ fn (tv)
                    fn-type $ Fn TwigVal $ -> (Result Number String)
                    match tv
                      (:map entries)
                        match
                          twig-map-find entries $ TwigKey :tag |value
                          (:some v)
                            match v
                              (:number n) (Result :ok n)
                              _ $ Result :err "|expected number"
                          (:none) (Result :err "|missing :value")
                      _ $ Result :err "|expected map"
                  store $ TwigVal :map $ []
                    twig-entry-tag |value $ TwigVal :number 1
                  changes $ [] $ TwigChange :assoc (TwigKey :tag |value) (TwigVal :number 2)
                assert= (Result :ok 2) (validate-server-patch store 7 7 changes decode-result)
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-revision-mismatch)
              :code $ quote $ let
                  decode-result $ fn (tv)
                    fn-type $ Fn TwigVal $ -> (Result TwigVal String)
                    Result :ok tv
                  store $ TwigVal :map $ []
                    twig-entry-tag |value $ TwigVal :number 1
                  changes $ assert-type ([]) (List TwigChange)
                assert=
                  Result :err $ ClientPatchError :revision-mismatch 8 7
                  validate-server-patch store 7 8 changes decode-result
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-invalid-patch-atomically)
              :code $ quote $ let
                  decode-result $ fn (tv)
                    fn-type $ Fn TwigVal $ -> (Result TwigVal String)
                    Result :ok tv
                  store $ TwigVal :map $ []
                    twig-entry-tag |stable $ TwigVal :number 1
                  changes $ []
                    TwigChange :assoc (TwigKey :tag |temporary) (TwigVal :number 2)
                    TwigChange :update (TwigKey :tag |missing)
                      TwigChange :replace $ TwigVal :number 3
                assert= true $ match (validate-server-patch store 9 9 changes decode-result)
                  (:err error)
                    match error
                      (:invalid-patch _) true
                      _ false
                  _ false
                assert=
                  TwigVal :map $ [] $ twig-entry-tag |stable (TwigVal :number 1)
                  , store
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-type-changing-replacement)
              :code $ quote $ assert= true
                let
                    db app.schema/database
                    store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                    changes $ [] $ TwigChange :replace (TwigVal :string |not-a-store)
                  match (validate-store-patch store 9 9 changes)
                    (:err error)
                      match error
                        (:invalid-result _) true
                        _ false
                    _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-corrupt-result-atomically)
              :code $ quote $ let
                  db app.schema/database
                  store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                  original-count $ :count store
                  original-color $ :color store
                  changes $ []
                    TwigChange :assoc (TwigKey :tag |count) (TwigVal :number 2)
                    TwigChange :assoc (TwigKey :tag |color) (TwigVal :number 42)
                assert= true $ match (validate-store-patch store 9 9 changes)
                  (:err error)
                    match error
                      (:invalid-result detail) (includes? detail |:color)
                      _ false
                  _ false
                assert= original-count $ :count store
                assert= original-color $ :color store
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-corrupt-nested-patch)
              :code $ quote $ assert= true
                let
                    db app.schema/database
                    store $ app.twig.container/twig-container db app.schema/session $ app.twig.container/twig-shared db 0
                    changes $ [] $ TwigChange :update (TwigKey :tag |session)
                      TwigChange :assoc (TwigKey :tag |id) (TwigVal :string |not-a-number)
                  match (validate-store-patch store 9 9 changes)
                    (:err error)
                      match error
                        (:invalid-result detail) (includes? detail |:id)
                        _ false
                    _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |checks-generic-scalar-result)
              :code $ quote $ let
                  decode-number $ fn (tv)
                    fn-type $ Fn TwigVal $ -> (Result Number String)
                    match tv
                      (:number n) (Result :ok n)
                      _ $ Result :err "|expected number, got string"
                  changes $ [] $ TwigChange :replace (TwigVal :string |different-type)
                assert= true $ match
                  validate-server-patch (TwigVal :number 1) 9 9 changes decode-number
                  (:err error)
                    match error
                      (:invalid-result detail) (includes? detail "|expected number, got string")
                      _ false
                  _ false
              :tags $ #{} :client
        'validate-store-patch $ %{} 'CodeEntry
          :doc "|Apply wire changes to a map projected from the validated Store, then reconstruct the entire nominal Store before publishing."
          :code $ quote $ defn validate-store-patch (store local-revision base-revision changes)
            validate-server-patch (schema/store->twig-val store) local-revision base-revision changes schema/twig-val->store
          :examples $ []
          :schema $ quote $ Fn schema/Store Number Number (List TwigChange)
            -> $ Result schema/Store ClientPatchError
      :ns $ %{} 'NsEntry
        :doc "|Template browser runtime (do not edit per app): connection lifecycle, validated Store patches, partition caches with ACK/resync, cold-query transport. Business code is reached only through app.hooks.client."
        :code $ quote $ ns app.sync.client
          :require
            respo.core :refer $ render! clear-cache! realize-ssr! div <>
            respo.cursor :refer $ update-states
            app.schema :as schema
            app.schema :refer $ Op
            app.config :as config
            ws-edn.client :refer $ ws-connect! ws-send! ws-set-on-data!
            recollect.edn-diff :refer $ TwigVal TwigKey TwigEntry TwigChange TwigPatchError try-patch-twig-val twig-patch-error-message twig-entry-tag twig-map-find
            |url-parse :default url-parse
            |bottom-tip :default hud!
            |./calcit.build-errors.mjs :default client-errors
            cumulo-util.activity :refer $ watch-browser-lifecycle! page-visible?
            js-ffi.browser :as browser
            respo.ffi.browser :refer $ narrow-element
            js-ffi.shared :refer $ console-error!
            cumulo-reel.partition :refer $ PartitionSlot apply-partition-deltas
            app.hooks.client :as hooks
            js-ffi.contract :as contract
    'app.sync.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *client-caches ({})
          :examples $ []
          :schema $ quote $ Ref (Map Number schema/Store)
        '*client-states $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *client-states ({})
          :examples $ []
          :schema $ quote $ Ref (Map Number ClientSyncState)
        '*dirty-clients $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *dirty-clients (#{})
          :examples $ []
          :schema $ quote $ Ref (Set Number)
        '*dirty-partitions $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *dirty-partitions
            assert-type (#{}) (Set schema/PartitionKey)
          :examples $ []
          :schema $ quote $ Ref (Set schema/PartitionKey)
        '*initial-db $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *initial-db
            if
              path-exists? $ dbg storage-file
              do (println "|Found local EDN data")
                match
                  read-persisted-database $ read-file storage-file
                  (:ok db) db
                  (:err error)
                    do (eprintln "|Invalid persisted database, starting empty:" error) schema/database
              do (println "|Found no data") schema/database
          :examples $ []
          :schema $ quote $ Ref schema/Db
        '*partition-epoch $ %{} 'CodeEntry
          :doc "|Monotonic epoch source seeded from process start; a recreated partition never reuses an old revision lineage."
          :code $ quote $ defref *partition-epoch (unix-time-ms)
          :examples $ []
          :schema $ quote $ Ref Number
        '*partition-metrics $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *partition-metrics empty-partition-metrics
          :examples $ []
          :schema $ quote $ Ref PartitionMetrics
        '*partition-payloads $ %{} 'CodeEntry
          :doc "|Encoded single-delta patch per partition, reused by every subscriber at the previous revision."
          :code $ quote $ defref *partition-payloads
            assert-type ({}) (Map schema/PartitionKey CachedPayload)
          :examples $ []
          :schema $ quote $ Ref (Map schema/PartitionKey CachedPayload)
        '*partition-progress $ %{} 'CodeEntry
          :doc "|Per-connection subscription progress: acknowledged revision and pending send for each partition."
          :code $ quote $ defref *partition-progress
            assert-type ({})
              Map Number $ Map schema/PartitionKey PartitionProgress
          :examples $ []
          :schema $ quote $ Ref
            Map Number $ Map schema/PartitionKey PartitionProgress
        '*partitions $ %{} 'CodeEntry
          :doc "|Live partitions with at least one subscribed connection; each keeps one view, revision and bounded delta history."
          :code $ quote $ defref *partitions
            assert-type ({})
              Map schema/PartitionKey $ PartitionState schema/PartitionKey schema/PartitionView
          :examples $ []
          :schema $ quote $ Ref
            Map schema/PartitionKey $ PartitionState schema/PartitionKey TwigVal
        '*reader-reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reader-reel @*reel
          :examples $ []
          :schema $ quote $ Ref (cumulo-reel.core/ReelState schema/Db)
        '*reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reel
            cumulo-reel.core/ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :examples $ []
          :schema $ quote $ Ref (cumulo-reel.core/ReelState schema/Db)
        '*shared-twig-cache $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *shared-twig-cache (SharedTwigCache :revision -1 :value None)
          :examples $ []
          :schema $ quote $ Ref SharedTwigCache
        '*sync-metrics $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *sync-metrics
            SyncMetrics :last-diff-latency-ms 0 :last-patch-bytes 0 :last-snapshot-bytes 0 :last-visited-nodes 0 :last-emitted-ops 0 :budget-fallback-count 0 :pending-clients 0 :slow-clients 0 :resync-count 0 :patch-attempts 0 :snapshot-attempts 0 :last-revision 0
          :examples $ []
          :schema $ quote $ Ref SyncMetrics
        '*sync-retry-scheduled? $ %{} 'CodeEntry
          :doc "|Whether a slower backpressure retry callback is pending."
          :code $ quote $ defref *sync-retry-scheduled? false
          :examples $ []
          :schema $ quote $ Ref Bool
        '*sync-revision $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *sync-revision 0
          :examples $ []
          :schema $ quote $ Ref Number
        '*sync-scheduled? $ %{} 'CodeEntry
          :doc "|Whether a fast coalesced server sync callback is pending."
          :code $ quote $ defref *sync-scheduled? false
          :examples $ []
          :schema $ quote $ Ref Bool
        'CachedPayload $ %{} 'CodeEntry
          :doc "|Encoded latest single-delta patch of one partition lineage and revision."
          :code $ quote $ defstruct CachedPayload (:epoch Number) (:revision Number) (:payload String)
          :examples $ []
          :schema $ quote StructDef
        'ClientSyncState $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct ClientSyncState (:status Tag) (:last-heartbeat Number) (:acked-rev Number) (:dirty-rev Number)
            :sent-rev $ Option Number
            :sent-store $ Option app.schema/Store
            :in-flight? Bool
            :needs-snapshot? Bool
            :slow-client? Bool
            :last-send-outcome $ Option Tag
          :examples $ []
          :schema $ quote StructDef
        'DiffBudget $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct DiffBudget
            :max-visited $ Option Number
            :max-emitted $ Option Number
          :examples $ []
          :schema $ quote StructDef
        'DiffBudgetReason $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum DiffBudgetReason (:visited-nodes) (:emitted-ops)
          :examples $ []
          :schema $ quote EnumDef
        'DiffOutcome $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum DiffOutcome
            :complete (List recollect.edn-diff/TwigChange) app.sync.server/DiffStats
            :budget-exceeded app.sync.server/DiffBudgetReason app.sync.server/DiffStats
          :examples $ []
          :schema $ quote EnumDef
        'DiffStats $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct DiffStats (:visited-nodes Number) (:emitted-ops Number)
          :examples $ []
          :schema $ quote StructDef
        'PartitionMetrics $ %{} 'CodeEntry
          :doc "|Partition sync counters. diffs counts partition diff computations, independent of subscriber count; sends count per-connection fan-out."
          :code $ quote $ defstruct PartitionMetrics (:advances Number) (:diffs Number) (:resets Number) (:snapshot-sends Number) (:delta-sends Number) (:reused-payloads Number) (:drops Number) (:queries Number) (:live-partitions Number)
          :examples $ []
          :schema $ quote StructDef
        'SharedTwigCache $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct SharedTwigCache (:revision Number)
            :value $ Option app.schema/SharedTwig
          :examples $ []
          :schema $ quote StructDef
        'SyncDiffPlan $ %{} 'CodeEntry
          :doc "|Atomic server decision. Snapshot variants carry statistics and an optional budget reason but never partial changes."
          :code $ quote $ defenum SyncDiffPlan
            :snapshot app.sync.server/DiffStats $ Option app.sync.server/DiffBudgetReason
            :patch (List recollect.edn-diff/TwigChange) app.sync.server/DiffStats
            :idle app.sync.server/DiffStats
          :examples $ []
          :schema $ quote EnumDef
        'SyncMetrics $ %{} 'CodeEntry
          :doc "|Application-level synchronization latency, wire-byte, deterministic diff-work, budget-fallback, revision, resync, pending-client, and slow-client metrics; pending and slow fields are gauges refreshed on read."
          :code $ quote $ defstruct SyncMetrics (:last-diff-latency-ms Number) (:last-patch-bytes Number) (:last-snapshot-bytes Number) (:last-visited-nodes Number) (:last-emitted-ops Number) (:budget-fallback-count Number) (:pending-clients Number) (:slow-clients Number) (:resync-count Number) (:patch-attempts Number) (:snapshot-attempts Number) (:last-revision Number)
          :examples $ []
          :schema $ quote StructDef
        'ack-partition! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn ack-partition! (sid key epoch revision)
            update-progress! sid $ fn (progress)
              match (get progress key)
                (:some current)
                  assoc progress key $ ack-partition-progress current epoch revision
                (:none) progress
            request-sync!
          :examples $ []
          :schema $ quote $ Fn Number schema/PartitionKey Number Number (-> Unit) (:features :io :state)
        'ack-partition-progress-for! $ %{} 'CodeEntry
          :doc "|Apply the acknowledgement a client sends after applying the given partition state's revision; used by ack-partition! and regression tests."
          :code $ quote $ defn ack-partition-progress-for! (sid state)
            update-progress! sid $ fn (progress)
              match
                get progress $ :key state
                (:some current)
                  assoc progress (:key state)
                    ack-partition-progress current (:epoch state) (:revision state)
                (:none) progress
          :examples $ []
          :schema $ quote $ Fn Number (PartitionState schema/PartitionKey TwigVal) (-> Unit) (:features :state)
        'acknowledge-client! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn acknowledge-client! (sid revision)
            let
                state $ .unwrap $ get @*client-states sid
              when
                = (Some revision) (:sent-rev state)
                match (:sent-store state)
                  (:some sent-store) (swap! *client-caches assoc sid sent-store)
                  (:none) &unit
                swap! *client-states update sid $ fn (current)
                  fn-type $ Fn ClientSyncState $ -> ClientSyncState
                  next-sync-ack-state current revision
                when
                  > (:dirty-rev state) revision
                  swap! *dirty-clients include sid
                  request-sync!
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number Number (-> Unit) (:features :io :state)
        'assoc-client-state-field $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn assoc-client-state-field (states sid field value)
            assoc states sid $ assoc
              .unwrap-or (get states sid) ({})
              , field value
          :examples $ []
          :schema $ quote $ Fn
            Map Number $ Map Tag V
            , Number Tag V
              -> $ Map Number $ Map Tag V
              :generics V
          :tests $ []
            %{} 'TestEntry
              :name |updates-one-client-without-changing-other-fields
              :code $ quote $ let
                  state $ {} (:status :active)
                    :opaque $ [] 1 |text
                    :dirty-rev 3
                  other $ {} $ :status :idle
                  states $ decode-map-as
                    {} (1 state) (2 other)
                    Map Number $ Map Tag Dynamic
                assert=
                  {}
                    1 $ {} (:status :active)
                      :opaque $ [] 1 |text
                      :dirty-rev 7
                    2 other
                  assoc-client-state-field states 1 :dirty-rev 7
                assert= (Some state) (get states 1)
              :tags $ #{} :server
            %{} 'TestEntry (:name |creates-missing-client-state-map)
              :code $ quote $ assert=
                {} $ 9 $ {} (:last-heartbeat 123)
                assoc-client-state-field ({}) 9 :last-heartbeat 123
              :tags $ #{} :server
        'collect-partitions! $ %{} 'CodeEntry
          :doc "|Reclaim partitions no connection subscribes to, bounding live partition count and memory; a later subscriber gets a fresh epoch."
          :code $ quote $ defn collect-partitions! ()
            let
                live $ .foldl (map-entries @*partition-progress)
                  assert-type (#{}) (Set schema/PartitionKey)
                  fn (acc pair)
                    fn-type $ Fn (Set schema/PartitionKey)
                      MapEntry Number $ Map schema/PartitionKey PartitionProgress
                      -> $ Set schema/PartitionKey
                    let
                        _sid $ :key pair
                        raw-progress $ :value pair
                      union acc $ keys $ assert-type raw-progress (Map schema/PartitionKey PartitionProgress)
              swap! *partitions $ fn (partitions)
                fn-type $ Fn
                  Map schema/PartitionKey $ PartitionState schema/PartitionKey TwigVal
                  -> $ Map schema/PartitionKey $ PartitionState schema/PartitionKey TwigVal
                .filter-map-kv partitions $ fn (key state)
                  fn-type $ Fn schema/PartitionKey (PartitionState schema/PartitionKey TwigVal)
                    -> $ MapEntryDecision schema/PartitionKey $ PartitionState schema/PartitionKey TwigVal
                  if (contains? live key) (MapEntryDecision :keep key state) (MapEntryDecision :drop)
              , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'count-partition-event! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn count-partition-event! (kind)
            swap! *partition-metrics $ fn (m)
              fn-type $ Fn PartitionMetrics $ -> PartitionMetrics
              match kind
                :advance $ struct-with m $ :advances
                  inc $ :advances m
                :diff $ struct-with m $ :diffs
                  inc $ :diffs m
                :reset $ struct-with m $ :resets
                  inc $ :resets m
                :snapshot $ struct-with m $ :snapshot-sends
                  inc $ :snapshot-sends m
                :delta $ struct-with m $ :delta-sends
                  inc $ :delta-sends m
                :reuse $ struct-with m $ :reused-payloads
                  inc $ :reused-payloads m
                :drop $ struct-with m $ :drops
                  inc $ :drops m
                :query $ struct-with m $ :queries
                  inc $ :queries m
                _ m
            , &unit
          :examples $ []
          :schema $ quote $ Fn Tag (-> Unit) (:features :state)
        'default-client-sync-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def default-client-sync-state
            ClientSyncState :status :idle :last-heartbeat 0 :acked-rev 0 :dirty-rev 0 :sent-rev None :sent-store None :in-flight? false :needs-snapshot? true :slow-client? false :last-send-outcome None
          :examples $ []
          :schema $ quote ClientSyncState
        'diff-store-budgeted $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn diff-store-budgeted (old-store new-store budget)
            let
                changes $ diff-twig-val (schema/store->twig-val old-store) (schema/store->twig-val new-store)
                emitted $ .len changes
                stats $ DiffStats :visited-nodes emitted :emitted-ops emitted
                exceeded? $ match (:max-emitted budget)
                  (:some limit) (> emitted limit)
                  (:none) false
              if exceeded?
                DiffOutcome :budget-exceeded (DiffBudgetReason :emitted-ops) stats
                DiffOutcome :complete changes stats
          :examples $ []
          :schema $ quote $ Fn schema/Store schema/Store DiffBudget (-> DiffOutcome)
        'dispatch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch! (op sid)
            let
                op-id $ generate-id!
                op-time $ now-ms
              if config/dev? $ println |Dispatch! (str op) sid
              match op
                (:effect/persist) (persist-db!)
                (:effect/ping)
                  wss-send! sid $ format-cirru-edn $ schema/ServerMessage :effect/pong
                (:reel/reset)
                  do
                    reset! *reel $ struct-with @*reel
                      :db $ :base @*reel
                      :records $ []
                    mark-all-partitions-dirty!
                    request-sync!
                (:reel/merge)
                  do
                    reset! *reel $ struct-with @*reel
                      :base $ :db @*reel
                      :records $ []
                      :merged? true
                    mark-all-partitions-dirty!
                    request-sync!
                (:session/connect)
                  dispatch-domain! (schema/DomainOp :session/connect) sid op-id op-time
                (:session/disconnect)
                  dispatch-domain! (schema/DomainOp :session/disconnect) sid op-id op-time
                (:session/remove-message data)
                  dispatch-domain! (schema/DomainOp :session/remove-message data) sid op-id op-time
                (:user/log-in username password)
                  dispatch-domain! (schema/DomainOp :user/log-in username password) sid op-id op-time
                (:user/sign-up username password)
                  dispatch-domain! (schema/DomainOp :user/sign-up username password) sid op-id op-time
                (:user/log-out)
                  dispatch-domain! (schema/DomainOp :user/log-out) sid op-id op-time
                (:router/change data)
                  dispatch-domain! (schema/DomainOp :router/change data) sid op-id op-time
                (:kanban kanban-op)
                  dispatch-domain! (schema/DomainOp :kanban kanban-op) sid op-id op-time
                _ $ do (eprintln "|Ignoring client-local operation on server:" op) &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn Op Number (-> Unit) (:features :io :state)
          :tests $ [] $ %{} 'TestEntry (:name |reset-and-merge-preserve-reel-boundaries)
            :code $ quote $ let
                saved-reel @*reel
                saved-scheduled? @*sync-scheduled?
                base schema/database
              reset! *sync-scheduled? true
              reset! *reel $ cumulo-reel.core/ReelState :base base :db base :records ([]) :merged? false
              dispatch! (schema/Op :session/connect) 1
              let
                  after-connect @*reel
                dispatch! (schema/Op :reel/merge) 1
                let
                    after-merge @*reel
                  dispatch! (schema/Op :reel/reset) 1
                  let
                      after-reset @*reel
                    reset! *reel saved-reel
                    reset! *sync-scheduled? saved-scheduled?
                    assert= (if config/dev? 1 0) (reel-record-count after-connect)
                    assert= true $ :merged? after-merge
                    assert= 0 $ reel-record-count after-merge
                    assert= (:base after-merge) (:db after-reset)
            :tags $ #{} :server
        'dispatch-domain! $ %{} 'CodeEntry
          :doc "|Commit one domain operation to hot state, append its cold effects, then mark only the partitions it can affect before publication."
          :code $ quote $ defn dispatch-domain! (op sid op-id op-time)
            let
                db-before $ reel-db @*reel
              reset! *reel $ reel-reducer @*reel hooks/updater op sid op-id op-time config/dev?
              hooks/after-domain-op! db-before (reel-db @*reel) op sid op-id op-time
              mark-partitions-dirty! $ hooks/affected-partitions db-before op sid
              request-sync!
              , &unit
          :examples $ []
          :schema $ quote $ Fn schema/DomainOp Number String Number (-> Unit) (:features :io :state)
        'empty-diff-stats $ %{} 'CodeEntry
          :doc "|Zero work statistics used when an existing recovery state already requires a snapshot and no diff runs."
          :code $ quote $ def empty-diff-stats (DiffStats :visited-nodes 0 :emitted-ops 0)
          :examples $ []
          :schema $ quote DiffStats
        'empty-partition-metrics $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def empty-partition-metrics
            PartitionMetrics :advances 0 :diffs 0 :resets 0 :snapshot-sends 0 :delta-sends 0 :reused-payloads 0 :drops 0 :queries 0 :live-partitions 0
          :examples $ []
          :schema $ quote PartitionMetrics
        'ensure-partition! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn ensure-partition! (db key)
            when
              .none? $ get @*partitions key
              swap! *partitions assoc key $ new-partition key (next-partition-epoch!)
                schema/partition-view->twig-val $ hooks/project-partition db key
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/PartitionKey (-> Unit) (:features :state)
        'get-backup-path! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-backup-path! ()
            join-path $ [] calcit-dirname |backups $ str (unix-time-ms) |-snapshot.cirru
          :examples $ []
          :schema $ quote $ Fn (-> String) (:features :io)
        'get-shared-twig $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-shared-twig (reel revision)
            let
                cached @*shared-twig-cache
              if
                = revision $ :revision cached
                .unwrap $ :value cached
                let
                    value $ hooks/shared-twig (reel-db reel) (reel-record-count reel)
                  reset! *shared-twig-cache $ SharedTwigCache :revision revision :value $ Some value
                  , value
          :examples $ []
          :schema $ quote $ Fn (cumulo-reel.core/ReelState schema/Db) Number (-> schema/SharedTwig) (:features :state)
        'handle-client-message! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn handle-client-message! (message sid)
            match message
              (:sync/active client-revision) (mark-client-active! sid client-revision false)
              (:sync/heartbeat client-revision)
                do (touch-client! sid client-revision)
                  wss-send! sid $ format-cirru-edn $ schema/ServerMessage :effect/pong
                  , &unit
              (:sync/idle client-revision) (mark-client-idle! sid client-revision)
              (:sync/resume client-revision)
                do (record-resync!) (mark-client-active! sid client-revision true)
              (:sync/ack revision) (acknowledge-client! sid revision)
              (:dispatch op) (dispatch! op sid)
              (:query request-id query) (handle-query! sid request-id query)
              (:part/resync key) (resync-partition! sid key)
              (:part/ack key epoch revision) (ack-partition! sid key epoch revision)
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/ClientMessage Number (-> Unit) (:features :io :state)
        'handle-partition-send! $ %{} 'CodeEntry
          :doc "|Only an accepted send records a pending revision; backpressure retries later from the unchanged acknowledged baseline."
          :code $ quote $ defn handle-partition-send! (sid state outcome)
            match outcome
              (:accepted)
                update-progress! sid $ fn (progress)
                  assoc progress (:key state)
                    mark-partition-sent state $ get progress $ :key state
              (:backpressured)
                do (swap! *dirty-clients include sid) (request-sync-retry!)
              (:too-large)
                do
                  eprintln "|Partition payload is too large for client:" sid $ :key state
                  , &unit
              (:closed) &unit
          :examples $ []
          :schema $ quote $ Fn Number (PartitionState schema/PartitionKey TwigVal) wss.core/WssSendOutcome (-> Unit) (:features :io :state)
        'handle-query! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn handle-query! (sid request-id query) (count-partition-event! :query)
            wss-send! sid $ format-cirru-edn $ schema/ServerMessage :query/reply request-id
              hooks/answer-query (reel-db @*reel) sid query
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number String schema/Query (-> Unit) (:features :state)
        'handle-sync-send! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn handle-sync-send! (sid revision new-store outcome)
            swap! *client-states update sid $ fn (current)
              fn-type $ Fn ClientSyncState $ -> ClientSyncState
              next-sync-send-state current revision new-store outcome
            match outcome
              (:accepted) &unit
              (:backpressured)
                do (swap! *dirty-clients include sid) (request-sync-retry!)
              (:too-large) (println "|WebSocket sync payload is too large for client:" sid)
              (:closed) &unit
          :examples $ []
          :schema $ quote $ Fn Number Number schema/Store wss.core/WssSendOutcome (-> Unit) (:features :io :state)
        'heartbeat-timeout $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def heartbeat-timeout 12000
          :examples $ []
          :schema $ quote Number
        'invalidate-sync-caches! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn invalidate-sync-caches! ()
            reset! *shared-twig-cache $ SharedTwigCache :revision -1 :value None
            reset! *client-caches $ {}
            each (keys @*client-states)
              fn (sid)
                fn-type $ Fn Number $ -> Unit
                swap! *client-states update sid $ fn (state)
                  fn-type $ Fn ClientSyncState $ -> ClientSyncState
                  struct-with state (:needs-snapshot? true) (:in-flight? false) (:sent-rev None) (:sent-store None)
                when
                  = :active $ :status $ .unwrap (get @*client-states sid)
                  swap! *dirty-clients include sid
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'legacy-false? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn legacy-false? (value)
            or (nil? value) (&= false value)
          :examples $ []
          :schema $ quote $ Fn Dynamic (-> Bool) (:open :reflect)
        'mark-all-partitions-dirty! $ %{} 'CodeEntry
          :doc "|Used when the whole database may have changed (reel reset/merge, hot reload)."
          :code $ quote $ defn mark-all-partitions-dirty! ()
            mark-partitions-dirty! $ keys @*partitions
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'mark-client-active! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn mark-client-active! (sid client-revision force-snapshot?)
            let
                state $ .unwrap-or (get @*client-states sid) default-client-sync-state
                resumed? $ or force-snapshot? $ not= :active (:status state)
                next-state $ struct-with state (:status :active)
                  :last-heartbeat $ now-ms
                  :acked-rev $ if resumed? client-revision $ :acked-rev state
                  :dirty-rev @*sync-revision
                  :in-flight? $ if resumed? false $ :in-flight? state
                  :needs-snapshot? $ if resumed? true $ :needs-snapshot? state
                  :sent-rev $ if resumed? None $ :sent-rev state
                  :sent-store $ if resumed? None $ :sent-store state
              swap! *client-states assoc sid next-state
              when resumed? (swap! *client-caches remove-client-cache sid) (swap! *dirty-clients include sid) (release-partition-sends! sid) (request-sync!)
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number Number Bool (-> Unit) (:features :io :state)
        'mark-client-idle! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn mark-client-idle! (sid client-revision)
            when
              .some? $ get @*client-states sid
              swap! *client-states update sid $ fn (state)
                fn-type $ Fn ClientSyncState $ -> ClientSyncState
                struct-with state (:status :idle) (:acked-rev client-revision) (:in-flight? false) (:needs-snapshot? true) (:sent-rev None) (:sent-store None)
              swap! *client-caches remove-client-cache sid
              swap! *dirty-clients remove-dirty-client sid
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number Number (-> Unit) (:features :state)
        'mark-clients-dirty! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn mark-clients-dirty! (revision)
            each (keys @*client-states)
              fn (sid)
                fn-type $ Fn Number $ -> Unit
                let
                    state $ .unwrap $ get @*client-states sid
                  swap! *client-states assoc sid $ struct-with state $ :dirty-rev revision
                  when
                    = :active $ :status state
                    swap! *dirty-clients include sid
          :examples $ []
          :schema $ quote $ Fn Number (-> Unit) (:features :state)
        'mark-partitions-dirty! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn mark-partitions-dirty! (partition-keys)
            swap! *dirty-partitions $ fn (dirty)
              fn-type $ Fn (Set schema/PartitionKey)
                -> $ Set schema/PartitionKey
              union dirty partition-keys
            , &unit
          :examples $ []
          :schema $ quote $ Fn (Set schema/PartitionKey) (-> Unit) (:features :state)
        'next-partition-epoch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn next-partition-epoch! () (swap! *partition-epoch inc) @*partition-epoch
          :examples $ []
          :schema $ quote $ Fn (-> Number) (:features :state)
        'next-sync-ack-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn next-sync-ack-state (current revision)
            struct-with current (:acked-rev revision) (:in-flight? false) (:sent-rev None) (:sent-store None)
          :examples $ []
          :schema $ quote $ Fn ClientSyncState Number (-> ClientSyncState)
          :tests $ []
            %{} 'TestEntry
              :name |repeated-backpressure-converges-to-latest-revision
              :code $ quote $ let
                  db schema/database
                  store $ app.twig.container/twig-container db schema/session $ app.twig.container/twig-shared db 0
                  s0 $ struct-with default-client-sync-state $ :status :active
                  s1 $ next-sync-send-state s0 5 store $ wss.core/WssSendOutcome :backpressured
                  s2 $ next-sync-send-state s1 8 store $ wss.core/WssSendOutcome :accepted
                  s3 $ next-sync-ack-state s2 8
                assert= 8 $ :acked-rev s3
                assert= false $ :in-flight? s3
              :tags $ #{} :server
            %{} 'TestEntry (:name |preserves-extra-state-fields)
              :code $ quote $ let
                  base $ struct-with default-client-sync-state (:status :active) (:in-flight? true)
                    :sent-rev $ Some 7
                    :dirty-rev 9
                  next $ next-sync-ack-state base 7
                assert= 7 $ :acked-rev next
                assert= false $ :in-flight? next
                assert= None $ :sent-rev next
                assert= 9 $ :dirty-rev next
              :tags $ #{} :server
        'next-sync-metrics $ %{} 'CodeEntry
          :doc "|Purely advance synchronization counters for one attempted snapshot or patch send."
          :code $ quote $ defn next-sync-metrics (metrics message-kind revision diff-latency payload stats budget-fallback?)
            struct-with metrics (:last-diff-latency-ms diff-latency)
              :last-patch-bytes $ if (= message-kind :patch) payload.utf8-byte-count $ :last-patch-bytes metrics
              :last-snapshot-bytes $ if (= message-kind :snapshot) payload.utf8-byte-count $ :last-snapshot-bytes metrics
              :last-visited-nodes $ :visited-nodes stats
              :last-emitted-ops $ :emitted-ops stats
              :budget-fallback-count $ if
                and budget-fallback? $ not= revision $ :last-revision metrics
                inc $ :budget-fallback-count metrics
                :budget-fallback-count metrics
              :patch-attempts $ if (= message-kind :patch)
                inc $ :patch-attempts metrics
                :patch-attempts metrics
              :snapshot-attempts $ if (= message-kind :snapshot)
                inc $ :snapshot-attempts metrics
                :snapshot-attempts metrics
              :last-revision revision
          :examples $ []
          :schema $ quote $ Fn SyncMetrics Tag Number Number String DiffStats Bool (-> SyncMetrics)
          :tests $ [] $ %{} 'TestEntry (:name |advances-patch-and-snapshot-counters)
            :code $ quote $ let
                initial $ SyncMetrics :last-diff-latency-ms 0 :last-patch-bytes 0 :last-snapshot-bytes 0 :last-visited-nodes 0 :last-emitted-ops 0 :budget-fallback-count 0 :pending-clients 0 :slow-clients 0 :resync-count 0 :patch-attempts 0 :snapshot-attempts 0 :last-revision 0
                patch-stats $ %{} DiffStats (:visited-nodes 7) (:emitted-ops 3)
                snapshot-stats $ %{} DiffStats (:visited-nodes 9) (:emitted-ops 4)
                after-patch $ next-sync-metrics initial :patch 7 3 "|A😀" patch-stats false
                after-fallback $ next-sync-metrics after-patch :snapshot 8 2 |ignored snapshot-stats true
                after-retry $ next-sync-metrics after-fallback :snapshot 8 2 |ignored snapshot-stats true
              assert=
                SyncMetrics :last-diff-latency-ms 2 :last-patch-bytes 5 :last-snapshot-bytes 7 :last-visited-nodes 9 :last-emitted-ops 4 :budget-fallback-count 1 :pending-clients 0 :slow-clients 0 :resync-count 0 :patch-attempts 1 :snapshot-attempts 1 :last-revision 8
                , after-fallback
              assert= 1 $ :budget-fallback-count after-retry
              assert= 2 $ :budget-fallback-count $ next-sync-metrics after-retry :snapshot 9 2 |ignored snapshot-stats true
            :tags $ #{} :server
        'next-sync-send-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn next-sync-send-state (current revision new-store outcome)
            match outcome
              (:accepted)
                struct-with current
                  :sent-rev $ Some revision
                  :sent-store $ Some new-store
                  :in-flight? true
                  :needs-snapshot? false
                  :slow-client? false
                  :last-send-outcome $ Some :accepted
              (:backpressured)
                struct-with current
                  :dirty-rev $ if
                    > revision $ :dirty-rev current
                    , revision $ :dirty-rev current
                  :slow-client? true
                  :last-send-outcome $ Some :backpressured
              (:too-large)
                struct-with current (:needs-snapshot? true) (:slow-client? true)
                  :last-send-outcome $ Some :too-large
              (:closed)
                struct-with current (:status :idle) (:in-flight? false) (:sent-rev None) (:sent-store None)
                  :last-send-outcome $ Some :closed
          :examples $ []
          :schema $ quote $ Fn ClientSyncState Number schema/Store wss.core/WssSendOutcome (-> ClientSyncState)
          :tests $ []
            %{} 'TestEntry (:name |accepted-records-pending-store)
              :code $ quote $ let
                  db schema/database
                  store $ app.twig.container/twig-container db schema/session $ app.twig.container/twig-shared db 0
                  base $ struct-with default-client-sync-state $ :status :active
                  next $ next-sync-send-state base 7 store $ wss.core/WssSendOutcome :accepted
                assert= (Some 7) (:sent-rev next)
                assert= (Some store) (:sent-store next)
                assert= true $ :in-flight? next
                assert= false $ :needs-snapshot? next
                assert= false $ :slow-client? next
                assert= (Some :accepted) (:last-send-outcome next)
              :tags $ #{} :server
            %{} 'TestEntry (:name |oversized-payload-requires-snapshot)
              :code $ quote $ let
                  db schema/database
                  store $ app.twig.container/twig-container db schema/session $ app.twig.container/twig-shared db 0
                  base $ struct-with default-client-sync-state $ :status :active
                  next $ next-sync-send-state base 7 store $ wss.core/WssSendOutcome :too-large
                assert= true $ :needs-snapshot? next
                assert= true $ :slow-client? next
                assert= (Some :too-large) (:last-send-outcome next)
              :tags $ #{} :server
            %{} 'TestEntry (:name |closed-clears-pending-send)
              :code $ quote $ let
                  db schema/database
                  store $ app.twig.container/twig-container db schema/session $ app.twig.container/twig-shared db 0
                  base $ struct-with default-client-sync-state (:status :active) (:in-flight? true)
                    :sent-rev $ Some 7
                    :sent-store $ Some store
                  next $ next-sync-send-state base 7 store $ wss.core/WssSendOutcome :closed
                assert= :idle $ :status next
                assert= false $ :in-flight? next
                assert= None $ :sent-rev next
                assert= None $ :sent-store next
                assert= (Some :closed) (:last-send-outcome next)
              :tags $ #{} :server
            %{} 'TestEntry (:name |backpressure-preserves-latest-dirty-revision)
              :code $ quote $ let
                  db schema/database
                  store $ app.twig.container/twig-container db schema/session $ app.twig.container/twig-shared db 0
                  base $ struct-with default-client-sync-state (:status :active) (:dirty-rev 5)
                  next $ next-sync-send-state base 7 store $ wss.core/WssSendOutcome :backpressured
                assert= 7 $ :dirty-rev next
                assert= true $ :slow-client? next
                assert= (Some :backpressured) (:last-send-outcome next)
              :tags $ #{} :server
            %{} 'TestEntry (:name |preserves-extra-fields-and-newer-dirty-revision)
              :code $ quote $ let
                  db schema/database
                  store $ app.twig.container/twig-container db schema/session $ app.twig.container/twig-shared db 0
                  base $ struct-with default-client-sync-state (:status :active) (:dirty-rev 10)
                  next $ next-sync-send-state base 7 store $ wss.core/WssSendOutcome :backpressured
                assert= 10 $ :dirty-rev next
              :tags $ #{} :server
        'now-ms $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn now-ms () (unix-time-ms)
          :examples $ []
          :schema $ quote $ Fn (-> Number) (:features :io)
        'on-exit! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-exit! () (persist-db!) (; println "|exit code is...") (quit! 0)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'partition-history-limit $ %{} 'CodeEntry
          :doc "|Retained deltas per partition; slower subscribers fall back to one bounded partition snapshot."
          :code $ quote $ def partition-history-limit 32
          :examples $ []
          :schema $ quote Number
        'partition-patch-payload $ %{} 'CodeEntry
          :doc "|Encode the latest single-delta patch once per partition revision; longer catch-up chains are encoded per send."
          :code $ quote $ defn partition-patch-payload (state deltas)
            let
                key $ :key state
                encode! $ fn ()
                  fn-type $ Fn $ -> String
                  let
                      payload $ format-cirru-edn $ schema/ServerMessage :part/patch key (:epoch state) deltas
                    when
                      = 1 $ .len deltas
                      swap! *partition-payloads assoc key $ CachedPayload :epoch (:epoch state) :revision (:revision state) :payload payload
                    , payload
              match (get @*partition-payloads key)
                (:some cached)
                  if
                    and
                      = 1 $ .len deltas
                      = (:epoch cached) (:epoch state)
                      = (:revision cached) (:revision state)
                    do (count-partition-event! :reuse) (:payload cached)
                    encode!
                (:none) (encode!)
          :examples $ []
          :schema $ quote $ Fn (PartitionState schema/PartitionKey TwigVal) (List cumulo-reel.partition/PartitionDelta) (-> String) (:features :state)
        'patch-operation-limit $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def patch-operation-limit 64
          :examples $ []
          :schema $ quote Number
        'persist-db! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn persist-db! ()
            let
                file-content $ format-cirru-edn $ struct-with (reel-db @*reel)
                  :sessions $ {}
                storage-path storage-file
                backup-path $ get-backup-path!
              check-write-file! storage-path file-content
              check-write-file! backup-path file-content
              hooks/persist!
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'progress-of $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn progress-of (sid)
            match (get @*partition-progress sid)
              (:some progress) progress
              (:none)
                assert-type ({}) (Map schema/PartitionKey PartitionProgress)
          :examples $ []
          :schema $ quote $ Fn Number
            -> $ Map schema/PartitionKey PartitionProgress
            :features :state
        'read-partition-metrics $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn read-partition-metrics ()
            struct-with @*partition-metrics $ :live-partitions $ .len @*partitions
          :examples $ []
          :schema $ quote $ Fn (-> PartitionMetrics) (:features :state)
        'read-persisted-database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn read-persisted-database (content)
            match (try-parse-cirru-edn-as content app.schema/Db)
              (:ok db) (Result :ok db)
              (:err error)
                Result :err $ schema/DatabaseDecodeError :invalid |db $ str "|Malformed persisted Cirru EDN: " error
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result schema/Db schema/DatabaseDecodeError
          :tests $ [] $ %{} 'TestEntry (:name |rejects-malformed-cirru-edn)
            :code $ quote $ match (read-persisted-database "|{} (:sessions")
              (:ok _) (raise |Expected-malformed-storage-error)
              (:err _) &unit
            :tags $ #{} :schema :server
        'read-sync-metrics $ %{} 'CodeEntry
          :doc "|Read counters plus pending and slow-client gauges computed from current connection state."
          :code $ quote $ defn read-sync-metrics ()
            let
                states $ distinct-values @*client-states
                pending-clients $ .len $ filter states
                  fn (state)
                    fn-type $ Fn ClientSyncState $ -> Bool
                    :in-flight? state
                slow-clients $ .len $ filter states
                  fn (state)
                    fn-type $ Fn ClientSyncState $ -> Bool
                    :slow-client? state
              struct-with @*sync-metrics (:pending-clients pending-clients) (:slow-clients slow-clients)
          :examples $ []
          :schema $ quote $ Fn (-> SyncMetrics) (:features :state)
          :tests $ [] $ %{} 'TestEntry
            :name |preserves-counters-and-derives-connection-gauges
            :code $ quote $ let
                saved-states @*client-states
                saved-metrics @*sync-metrics
              reset! *client-states $ {}
                1 $ struct-with default-client-sync-state (:in-flight? true) (:slow-client? false)
                2 $ struct-with default-client-sync-state (:in-flight? false) (:slow-client? true)
                3 $ struct-with default-client-sync-state (:in-flight? true) (:slow-client? true)
              reset! *sync-metrics $ struct-with saved-metrics (:resync-count 7) (:patch-attempts 11)
              let
                  result $ read-sync-metrics
                  unchanged? $ = @*sync-metrics $ struct-with saved-metrics (:resync-count 7) (:patch-attempts 11)
                reset! *client-states saved-states
                reset! *sync-metrics saved-metrics
                assert= 2 $ :pending-clients result
                assert= 2 $ :slow-clients result
                assert= 7 $ :resync-count result
                assert= 11 $ :patch-attempts result
                assert= true unchanged?
            :tags $ #{} :server
        'record-resync! $ %{} 'CodeEntry
          :doc "|Count one explicit client request for a full synchronization snapshot."
          :code $ quote $ defn record-resync! ()
            swap! *sync-metrics $ fn (metrics)
              fn-type $ Fn SyncMetrics $ -> SyncMetrics
              struct-with metrics $ :resync-count $ inc (:resync-count metrics)
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
          :tests $ [] $ %{} 'TestEntry
            :name |increments-resync-without-changing-other-counters
            :code $ quote $ let
                saved @*sync-metrics
              record-resync!
              record-resync!
              let
                  result @*sync-metrics
                reset! *sync-metrics saved
                assert= result $ struct-with saved $ :resync-count
                  + 2 $ :resync-count saved
            :tags $ #{} :server
        'record-sync-send! $ %{} 'CodeEntry
          :doc "|Record metrics for one synchronization send attempt before transport admission."
          :code $ quote $ defn record-sync-send! (message-kind revision diff-latency payload stats budget-fallback?)
            swap! *sync-metrics $ fn (metrics)
              fn-type $ Fn SyncMetrics $ -> SyncMetrics
              next-sync-metrics metrics message-kind revision diff-latency payload stats budget-fallback?
            , &unit
          :examples $ []
          :schema $ quote $ Fn Tag Number Number String DiffStats Bool (-> Unit) (:features :state)
        'reel-db $ %{} 'CodeEntry
          :doc "|Named adapter for the legacy generic ReelState database slot."
          :code $ quote $ defn reel-db (reel) (:db reel)
          :examples $ []
          :schema $ quote $ Fn (cumulo-reel.core/ReelState schema/Db) (-> schema/Db)
          :tests $ [] $ %{} 'TestEntry (:name |decodes-generic-reel-slot)
            :code $ quote $ let
                reel $ assert-type
                  %{} cumulo-reel.core/ReelState (:db schema/database) (:base schema/database)
                    :records $ []
                    :merged? false
                  cumulo-reel.core/ReelState schema/Db
              assert= schema/database $ reel-db reel
              assert= 0 $ reel-record-count reel
            :tags $ #{} :server
        'reel-record-count $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reel-record-count (reel)
            &list:count $ :records reel
          :examples $ []
          :schema $ quote $ Fn (cumulo-reel.core/ReelState schema/Db) (-> Number)
          :tests $ [] $ %{} 'TestEntry (:name |counts-heterogeneous-records)
            :code $ quote $ let
                recs $ []
                  [] (EdnValue :tag |first) (EdnValue :number 1) (EdnValue :string |op-1) (EdnValue :number 10)
                  [] (EdnValue :tag |second) (EdnValue :number 2) (EdnValue :string |op-2) (EdnValue :number 20)
                reel $ cumulo-reel.core/ReelState :db schema/database :base schema/database :records recs :merged? false
              assert= 2 $ reel-record-count reel
            :tags $ #{} :server
        'refresh-domain-reel $ %{} 'CodeEntry
          :doc "|Replay callbacks accept heterogeneous historical values; updater-from-reel decodes operation, session, ID and time before calling the typed domain updater. Validate the merged base before replay."
          :code $ quote $ defn refresh-domain-reel (reel base replay-updater)
            let
                next-base $ if (:merged? reel)
                  match
                    schema/decode-database $ :base reel
                    (:ok validated) validated
                    (:err error)
                      raise $ str |Invalid-reel-base: error
                  , base
                next-db $ cumulo-reel.core/play-records next-base (:records reel) replay-updater
              cumulo-reel.core/ReelState :base next-base :db next-db :records (:records reel) :merged? $ :merged? reel
          :examples $ []
          :schema $ quote $ Fn (cumulo-reel.core/ReelState LegacyDb) schema/Db
            Fn schema/Db EdnValue EdnValue EdnValue EdnValue (-> schema/Db) (:features :io)
            -> $ cumulo-reel.core/ReelState schema/Db
            :generics LegacyDb
            :features :io
          :tests $ []
            %{} 'TestEntry (:expect-trap |Invalid-reel-base:) (:name |rejects-invalid-merged-base)
              :code $ quote $ let
                  reel $ cumulo-reel.core/ReelState :base 42 :db 42 :records ([]) :merged? true
                refresh-domain-reel reel schema/database updater-from-reel
              :tags $ #{} :server
            %{} 'TestEntry (:name |fresh-base-ignores-unmerged-old-base)
              :code $ quote $ let
                  base schema/database
                  reel $ cumulo-reel.core/ReelState :base 42 :db 42 :records ([]) :merged? false
                  refreshed $ refresh-domain-reel reel base updater-from-reel
                assert= base $ :base refreshed
                assert= base $ :db refreshed
                assert= ([]) (:records refreshed)
                assert= false $ :merged? refreshed
              :tags $ #{} :server
        'refresh-partitions! $ %{} 'CodeEntry
          :doc "|Advance each dirty live partition with exactly one projection and one bounded diff, before any connection is planned."
          :code $ quote $ defn refresh-partitions! (db)
            let
                dirty @*dirty-partitions
                part-budget $ cumulo-reel.partition/DiffBudget :max-emitted $ Some sync-diff-emitted-limit
              reset! *dirty-partitions $ assert-type (#{}) (Set schema/PartitionKey)
              each dirty $ fn (key)
                fn-type $ Fn schema/PartitionKey $ -> Unit
                match (get @*partitions key)
                  (:none) &unit
                  (:some raw-state)
                    let
                        state $ assert-type raw-state $ PartitionState schema/PartitionKey TwigVal
                        next-view $ schema/partition-view->twig-val $ hooks/project-partition db key
                        step $ advance-partition state next-view part-budget partition-history-limit patch-operation-limit
                      swap! *partitions assoc key $ :state step
                      count-partition-event! :diff
                      match (:advance step)
                        (:unchanged) &unit
                        (:delta _delta _stats) (count-partition-event! :advance)
                        (:reset _stats) (count-partition-event! :reset)
          :examples $ []
          :schema $ quote $ Fn schema/Db (-> Unit) (:features :state)
        'release-partition-sends! $ %{} 'CodeEntry
          :doc "|When a connection resumes after idling, forget sends whose ACK may have been lost; clients reject mismatched bases and resync."
          :code $ quote $ defn release-partition-sends! (sid)
            update-progress! sid $ fn (progress)
              .filter-map-kv progress $ fn (key item)
                fn-type $ Fn schema/PartitionKey PartitionProgress $ -> (MapEntryDecision schema/PartitionKey PartitionProgress)
                MapEntryDecision :keep key $ release-partition-send item
          :examples $ []
          :schema $ quote $ Fn Number (-> Unit) (:features :state)
        'remove-client-cache $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-client-cache (caches sid) (dissoc caches sid)
          :examples $ []
          :schema $ quote $ Fn (Map Number T) Number
            -> $ Map Number T
            :generics T
        'remove-dirty-client $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-dirty-client (clients sid) (exclude clients sid)
          :examples $ []
          :schema $ quote $ Fn (Set Number) Number
            -> $ Set Number
        'render-loop! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-loop! ()
            when
              not $ identical? @*reader-reel @*reel
              reset! *reader-reel @*reel
              swap! *sync-revision inc
              mark-clients-dirty! @*sync-revision
            sync-clients! @*reader-reel
            sync-partitions! $ reel-db @*reader-reel
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'request-sync! $ %{} 'CodeEntry
          :doc "|Request one bounded, coalesced server sync callback."
          :code $ quote $ defn request-sync! ()
            if @*sync-scheduled? &unit $ do (reset! *sync-scheduled? true)
              set-timeout! sync-coalesce-delay $ fn () (reset! *sync-scheduled? false) (render-loop!)
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'request-sync-retry! $ %{} 'CodeEntry
          :doc "|Request one slower retry without blocking new fast sync requests."
          :code $ quote $ defn request-sync-retry! ()
            if @*sync-retry-scheduled? &unit $ do (reset! *sync-retry-scheduled? true)
              set-timeout! sync-retry-delay $ fn () (reset! *sync-retry-scheduled? false)
                when
                  not $ empty? @*dirty-clients
                  request-sync!
                , &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'resolve-port $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn resolve-port ()
            fn-type $ Fn $ -> Number
            match (get-env |port)
              (:some value)
                match (parse-float value)
                  (:ok parsed) parsed
                  (:err _) (site-port)
              (:none) (site-port)
          :examples $ []
          :schema $ quote $ Fn (-> Number) (:features :io)
        'resync-partition! $ %{} 'CodeEntry
          :doc "|Forget progress for one partition so the next flush sends a fresh snapshot."
          :code $ quote $ defn resync-partition! (sid key)
            update-progress! sid $ fn (progress) (dissoc progress key)
            request-sync!
          :examples $ []
          :schema $ quote $ Fn Number schema/PartitionKey (-> Unit) (:features :io :state)
        'run-server! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn run-server! (port)
            wss-serve!
              {} $ :port port
              fn (data)
                fn-type $ Fn wss.core/WssEvent $ -> Unit
                match data
                  (:connect sid)
                    do
                      swap! *client-states assoc sid $ struct-with default-client-sync-state
                        :last-heartbeat $ now-ms
                        :dirty-rev @*sync-revision
                      dispatch! (schema/Op :session/connect) sid
                      println "|New client."
                  (:message sid msg)
                    match (try-parse-cirru-edn-as msg app.schema/ClientMessage)
                      (:ok message) (handle-client-message! message sid)
                      (:err error) (eprintln "|Invalid client message:" sid error)
                  (:disconnect sid)
                    do (println "|Client closed!")
                      dispatch! (schema/Op :session/disconnect) sid
                      swap! *client-caches remove-client-cache sid
                      swap! *client-states dissoc sid
                      swap! *dirty-clients remove-dirty-client sid
                      swap! *partition-progress dissoc sid
                  _ $ println "|unknown data:" data
                , &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number (-> Unit) (:features :io :state)
        'select-sync-diff $ %{} 'CodeEntry
          :doc "|Convert one atomic Recollect outcome into patch, snapshot, or idle policy while retaining the existing top-level patch-operation limit."
          :code $ quote $ defn select-sync-diff (outcome)
            match outcome
              (:budget-exceeded reason stats)
                SyncDiffPlan :snapshot stats $ Some reason
              (:complete changes stats)
                cond
                    empty? changes
                    SyncDiffPlan :idle stats
                  (> (.len changes) patch-operation-limit)
                    SyncDiffPlan :snapshot stats None
                  true $ SyncDiffPlan :patch changes stats
          :examples $ []
          :schema $ quote $ Fn DiffOutcome (-> SyncDiffPlan)
          :tests $ []
            %{} 'TestEntry (:name |budget-exceeded-discards-partial-path)
              :code $ quote $ let
                  stats $ DiffStats :visited-nodes 3 :emitted-ops 1
                  reason $ DiffBudgetReason :visited-nodes
                  outcome $ DiffOutcome :budget-exceeded reason stats
                assert=
                  SyncDiffPlan :snapshot stats $ Some reason
                  select-sync-diff outcome
              :tags $ #{} :server
            %{} 'TestEntry
              :name |complete-selects-idle-patch-and-operation-fallback
              :code $ quote $ let
                  stats $ DiffStats :visited-nodes 1 :emitted-ops 1
                  change $ TwigChange :replace $ TwigVal :number 2
                  idle-outcome $ DiffOutcome :complete ([]) stats
                  patch-outcome $ DiffOutcome :complete ([] change) stats
                  large-outcome $ DiffOutcome :complete (repeat change 65) stats
                assert= (SyncDiffPlan :idle stats) (select-sync-diff idle-outcome)
                assert=
                  SyncDiffPlan :patch ([] change) stats
                  select-sync-diff patch-outcome
                assert= (SyncDiffPlan :snapshot stats None) (select-sync-diff large-outcome)
              :tags $ #{} :server
            %{} 'TestEntry (:name |real-budget-overflow-is-atomic)
              :code $ quote $ let
                  db schema/database
                  s1 $ app.twig.container/twig-container db schema/session $ app.twig.container/twig-shared db 0
                  s2 $ struct-with s1 (:count 1) (:color |#fff)
                  budget $ DiffBudget :max-visited None :max-emitted $ Some 1
                  outcome $ diff-store-budgeted s1 s2 budget
                  plan $ select-sync-diff outcome
                assert= true $ match plan
                  (:snapshot _stats reason)
                    = reason $ Some $ DiffBudgetReason :emitted-ops
                  _ false
              :tags $ #{} :server
        'send-partition-action! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn send-partition-action! (sid action)
            match action
              (:drop key)
                do
                  update-progress! sid $ fn (progress) (dissoc progress key)
                  count-partition-event! :drop
                  wss-send! sid $ format-cirru-edn $ schema/ServerMessage :part/drop key
                  , &unit
              (:snapshot state)
                do (count-partition-event! :snapshot)
                  let
                      typed-view $ match
                        schema/twig-val->partition-view $ :view state
                        (:ok v) v
                        (:err detail) (raise detail)
                    handle-partition-send! sid state $ wss-send! sid $ format-cirru-edn
                      schema/ServerMessage :part/snapshot (:key state) (:epoch state) (:revision state) typed-view
              (:deltas state deltas)
                do (count-partition-event! :delta)
                  handle-partition-send! sid state $ wss-send! sid $ partition-patch-payload state deltas
          :examples $ []
          :schema $ quote $ Fn Number (cumulo-reel.partition/PartitionAction schema/PartitionKey TwigVal) (-> Unit) (:features :io :state)
        'site-port $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn site-port ()
            decode-map-as
              .unwrap $ get config/site :port
              , 'Number
          :examples $ []
          :schema $ quote $ Fn (-> Number)
        'site-storage-file $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn site-storage-file ()
            decode-map-as
              .unwrap $ get config/site :storage-file
              , 'String
          :examples $ []
          :schema $ quote $ Fn (-> String)
        'storage-file $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def storage-file
            if (empty? calcit-dirname)
              str calcit-dirname $ site-storage-file
              str calcit-dirname |/ $ site-storage-file
          :examples $ []
          :schema $ quote String
        'sweep-idle-clients! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sweep-idle-clients! ()
            let
                current-time $ now-ms
              each (keys @*client-states)
                fn (sid)
                  fn-type $ Fn Number $ -> Unit
                  let
                      state $ .unwrap $ get @*client-states sid
                    when
                      and
                        = :active $ :status state
                        >
                          - current-time $ :last-heartbeat state
                          , heartbeat-timeout
                      mark-client-idle! sid $ :acked-rev state
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'sync-client! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sync-client! (sid reel revision) (swap! *dirty-clients remove-dirty-client sid)
            let
                state $ .unwrap $ get @*client-states sid
              when
                and
                  = :active $ :status state
                  not $ :in-flight? state
                let
                    db $ reel-db reel
                  if-let
                    raw-session $ get (:sessions db) sid
                    let
                        session-data $ assert-type raw-session schema/Session
                        shared $ get-shared-twig reel revision
                        old-store-option $ get @*client-caches sid
                        new-store $ hooks/session-store db session-data shared
                        needs-snapshot? $ or (:needs-snapshot? state) (.none? old-store-option)
                        diff-start $ now-ms
                        diff-plan $ if needs-snapshot? (SyncDiffPlan :snapshot empty-diff-stats None)
                          select-sync-diff $ diff-store-budgeted (.unwrap old-store-option) new-store sync-diff-budget
                        diff-latency $ - (now-ms) diff-start
                        base-revision $ :acked-rev state
                      match diff-plan
                        (:snapshot stats budget-reason)
                          let
                              payload $ format-cirru-edn $ schema/ServerMessage :snapshot revision new-store
                            record-sync-send! :snapshot revision diff-latency payload stats $ .some? budget-reason
                            handle-sync-send! sid revision new-store $ wss-send! sid payload
                        (:patch changes stats)
                          let
                              payload $ format-cirru-edn $ schema/ServerMessage :patch base-revision revision changes
                            record-sync-send! :patch revision diff-latency payload stats false
                            handle-sync-send! sid revision new-store $ wss-send! sid payload
                        (:idle _stats) &unit
                    do (eprintln |Missing-typed-session-during-sync: sid) &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number (cumulo-reel.core/ReelState schema/Db) Number (-> Unit) (:features :io :state)
        'sync-clients! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sync-clients! (reel)
            when
              not $ empty? @*dirty-clients
              let
                  revision @*sync-revision
                  clients @*dirty-clients
                each clients $ fn (sid)
                  fn-type $ Fn Number $ -> Unit
                  when
                    .some? $ get @*client-states sid
                    sync-client! sid reel revision
            , &unit
          :examples $ []
          :schema $ quote $ Fn (cumulo-reel.core/ReelState schema/Db) (-> Unit) (:features :io :state)
        'sync-coalesce-delay $ %{} 'CodeEntry
          :doc "|Maximum coalescing delay in milliseconds for ordinary state updates."
          :code $ quote $ def sync-coalesce-delay 16
          :examples $ []
          :schema $ quote Number
        'sync-diff-budget $ %{} 'CodeEntry
          :doc "|Deterministic per-client diff budget; snapshot size and transport admission remain independent limits."
          :code $ quote $ def sync-diff-budget
            DiffBudget :max-visited (Some sync-diff-visited-limit) :max-emitted $ Some sync-diff-emitted-limit
          :examples $ []
          :schema $ quote DiffBudget
        'sync-diff-emitted-limit $ %{} 'CodeEntry
          :doc "|Operation-construction ceiling selected above the measured 10k workload maximum of 70001."
          :code $ quote $ def sync-diff-emitted-limit 80000
          :examples $ []
          :schema $ quote Number
        'sync-diff-visited-limit $ %{} 'CodeEntry
          :doc "|Visited-node ceiling selected above the measured 10k workload maximum of 40002."
          :code $ quote $ def sync-diff-visited-limit 50000
          :examples $ []
          :schema $ quote Number
        'sync-partitions! $ %{} 'CodeEntry
          :doc "|Partition synchronization over the WebSocket transport."
          :code $ quote $ defn sync-partitions! (db) (sync-partitions-with! db send-partition-action!)
          :examples $ []
          :schema $ quote $ Fn schema/Db (-> Unit) (:features :io :state)
        'sync-partitions-with! $ %{} 'CodeEntry
          :doc "|Advance dirty partitions once, then plan each active connection from its authorized partition set through an injectable transport; diff count is independent of subscriber count."
          :code $ quote $ defn sync-partitions-with! (db send!) (refresh-partitions! db)
            each (keys @*client-states)
              fn (sid)
                fn-type $ Fn Number $ -> Unit
                let
                    state $ .unwrap $ get @*client-states sid
                  when
                    = :active $ :status state
                    match
                      get (:sessions db) sid
                      (:none) &unit
                      (:some raw-session)
                        let
                            desired $ hooks/session-partitions db $ assert-type raw-session schema/Session
                          each desired $ fn (key)
                            fn-type $ Fn schema/PartitionKey $ -> Unit
                            ensure-partition! db key
                          let
                              progress $ .unwrap-or (get @*partition-progress sid)
                                assert-type ({}) (Map schema/PartitionKey PartitionProgress)
                              actions $ connection-actions @*partitions progress desired
                            each actions $ fn (action)
                              fn-type $ Fn (cumulo-reel.partition/PartitionAction schema/PartitionKey TwigVal) (-> Unit)
                              send! sid action
            collect-partitions!
          :examples $ []
          :schema $ quote $ Fn schema/Db
            Fn Number (cumulo-reel.partition/PartitionAction schema/PartitionKey TwigVal) (-> Unit) (:features :io :state)
            -> Unit
            :features :io :state
        'sync-retry-delay $ %{} 'CodeEntry
          :doc "|Retry delay in milliseconds after WebSocket backpressure."
          :code $ quote $ def sync-retry-delay 200
          :examples $ []
          :schema $ quote Number
        'touch-client! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn touch-client! (sid client-revision)
            let
                state $ .unwrap-or (get @*client-states sid) default-client-sync-state
              if
                = :active $ :status state
                swap! *client-states assoc sid $ struct-with state $ :last-heartbeat (now-ms)
                mark-client-active! sid client-revision true
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number Number (-> Unit) (:features :io :state)
        'update-progress! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn update-progress! (sid f)
            swap! *partition-progress assoc sid $ f $ progress-of sid
            , &unit
          :examples $ []
          :schema $ quote $ Fn Number
            Fn (Map schema/PartitionKey PartitionProgress)
              -> $ Map schema/PartitionKey PartitionProgress
            -> Unit
            :features :state
        'updater-from-reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn updater-from-reel (db op sid op-id op-time)
            let
                op-text $ match op
                  (:string s) s
                  _ $ edn:format op
                typed-op $ match (try-parse-cirru-edn-as op-text app.schema/DomainOp)
                  (:ok v) v
                  (:err detail)
                    raise $ str |Invalid-reel-operation: detail
                typed-sid $ match sid
                  (:number n) n
                  _ $ raise "|Invalid reel sid: expected number"
                typed-op-id $ match op-id
                  (:string s) s
                  _ $ raise "|Invalid reel op-id: expected string"
                typed-op-time $ match op-time
                  (:number n) n
                  _ $ raise "|Invalid reel op-time: expected number"
              hooks/updater db typed-op typed-sid typed-op-id typed-op-time
          :examples $ []
          :schema $ quote $ Fn schema/Db EdnValue EdnValue EdnValue EdnValue (-> schema/Db) (:features :io)
          :tests $ []
            %{} 'TestEntry (:name |live-reducer-matches-business-updater)
              :code $ quote $ let
                  base schema/database
                  op $ schema/DomainOp :session/connect
                  reel $ cumulo-reel.core/ReelState :base base :db base :records ([]) :merged? false
                  recorded $ reel-reducer reel hooks/updater op 1 |op-1 10 true
                  replayed $ refresh-domain-reel recorded base updater-from-reel
                assert= (:db recorded) (:db replayed)
              :tags $ #{} :server
            %{} 'TestEntry (:name |replays-legacy-operations-in-order)
              :code $ quote $ let
                  base schema/database
                  op1 $ schema/DomainOp :session/connect
                  op2 $ schema/DomainOp :router/change $ schema/Router :name :profile :target None
                  recs $ []
                    []
                      EdnValue :string $ format-cirru-edn op1
                      EdnValue :number 1
                      EdnValue :string |op-1
                      EdnValue :number 10
                    []
                      EdnValue :string $ format-cirru-edn op2
                      EdnValue :number 1
                      EdnValue :string |op-2
                      EdnValue :number 20
                  reel $ cumulo-reel.core/ReelState :base base :db base :records recs :merged? false
                  replayed $ refresh-domain-reel reel base updater-from-reel
                  expected $ hooks/updater (hooks/updater base op1 1 |op-1 10) op2 1 |op-2 20
                assert= expected $ :db replayed
              :tags $ #{} :server
            %{} 'TestEntry (:name |preserves-reset-and-merged-replay-base)
              :code $ quote $ let
                  base schema/database
                  connect-op $ schema/DomainOp :session/connect
                  reel $ assert-type
                    %{} cumulo-reel.core/ReelState (:db base) (:base base)
                      :records $ []
                      :merged? false
                    cumulo-reel.core/ReelState schema/Db
                  updated $ reel-reducer reel hooks/updater connect-op 1 |op-1 10 true
                  control-updater $ fn (db op sid op-id op-time)
                    fn-type $ Fn schema/Db Op Number String Number $ -> schema/Db
                    raise |Updater-must-not-run
                  reset $ reel-reducer updated control-updater (schema/Op :reel/reset) 1 |reset 20 true
                  merged $ reel-reducer updated control-updater (schema/Op :reel/merge) 1 |merge 30 true
                  refreshed $ refresh-domain-reel merged base updater-from-reel
                assert= base $ :db reset
                assert= ([]) (:records reset)
                assert= (:db updated) (:base merged)
                assert= (:db updated) (:db refreshed)
                assert= ([]) (:records merged)
              :tags $ #{} :server
            %{} 'TestEntry (:expect-trap |Invalid-reel-operation:) (:name |rejects-effect-record-during-replay)
              :code $ quote $ let
                  base schema/database
                  recs $ [] $ []
                    EdnValue :string $ format-cirru-edn $ schema/Op :effect/persist
                    EdnValue :number 1
                    EdnValue :string |op-1
                    EdnValue :number 10
                  reel $ cumulo-reel.core/ReelState :base base :db base :records recs :merged? false
                refresh-domain-reel reel base updater-from-reel
              :tags $ #{} :server
            %{} 'TestEntry (:expect-trap "|Invalid reel") (:name |rejects-invalid-record-metadata)
              :code $ quote $ let
                  base schema/database
                  op $ schema/DomainOp :session/connect
                  recs $ [] $ []
                    EdnValue :string $ format-cirru-edn op
                    EdnValue :string |bad-sid
                    EdnValue :string |op-1
                    EdnValue :number 10
                  reel $ cumulo-reel.core/ReelState :base base :db base :records recs :merged? false
                refresh-domain-reel reel base updater-from-reel
              :tags $ #{} :server
      :ns $ %{} 'NsEntry
        :doc "|Template server runtime (do not edit per app): Reel, session Store sync, partition registry and fan-out, ACK/backpressure, cold-query transport, persistence. Business code is reached only through app.hooks.server."
        :code $ quote $ ns app.sync.server
          :require (app.schema :as schema)
            app.schema :refer $ Op
            cumulo-reel.core :refer $ reel-reducer refresh-reel reel-schema
            app.config :as config
            recollect.edn-diff :refer $ TwigVal TwigChange diff-twig-val
            wss.core :refer $ wss-serve! wss-send!
            app.$meta :refer $ calcit-dirname
            calcit.std.fs :refer $ path-exists? check-write-file!
            calcit.std.date :refer $ Date get-time! get-timestamp extract-time
            calcit.std.path :refer $ join-path
            cumulo-reel.partition :refer $ PartitionState PartitionProgress advance-partition new-partition connection-actions mark-partition-sent ack-partition-progress release-partition-send
            app.hooks.server :as hooks
            calcit.std.time :refer $ set-timeout! set-interval!
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'twig-container $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-container (db session-data shared)
            let
                user-id-option $ :user-id session-data
                logged-in? $ .some? user-id-option
                router-data $ :router session-data
                router-name $ :name router-data
                router-view-data $ if logged-in?
                  match router-name
                    :home $ :pages shared
                    :profile $ Some $ :members shared
                    _ None
                  , None
                router-view $ RouterView :name router-name :target (:target router-data) :data router-view-data :router None
                messages-view $ .filter-map-kv (:messages session-data)
                  fn (id message)
                    fn-type $ Fn String app.schema/Message $ -> (MapEntryDecision String MessageView)
                    MapEntryDecision :keep id $ app.schema/MessageView :id (:id message) :text $ :text message
                session-view $ SessionView :user-id user-id-option :id
                  Some $ :id session-data
                  , :nickname (:nickname session-data) :router
                    RouterView :name router-name :target (:target router-data) :data None :router None
                    , :messages messages-view
                user-option $ match user-id-option
                  (:none) None
                  (:some user-id)
                    match
                      get (:users db) user-id
                      (:some user-data)
                        Some $ twig-user user-data
                      (:none) None
              Store :logged-in? logged-in? :session session-view :reel-length (:reel-length shared) :attached (:attached shared) :user user-option :router router-view :count
                if logged-in? (:session-count shared) 0
                , :color $ if logged-in? |#aaa |transparent
          :examples $ []
          :schema $ quote $ Fn app.schema/Db app.schema/Session SharedTwig (-> Store)
          :tests $ []
            %{} 'TestEntry (:name |typed-store-roundtrip)
              :code $ quote $ let
                  message $ app.schema/Message :id |m1 :text |hello
                  session-data $ app.schema/Session :user-id None :id 1 :nickname None :router (app.schema/Router :name :home :target None) :messages $ {} (|m1 message)
                  db $ app.schema/Db :sessions
                    {} $ 1 session-data
                    , :users ({}) :boards ({}) :settings $ {}
                  shared $ twig-shared db 0
                  store $ twig-container db session-data shared
                  session-view $ :session store
                  raw-message $ .unwrap $ get (:messages session-view) |m1
                  typed-message $ assert-type raw-message MessageView
                assert= true $ &struct:matches? store Store
                assert= (Result :ok store)
                  try-parse-cirru-edn-as (format-cirru-edn store) app.schema/Store
                assert= true $ &struct:matches? typed-message MessageView
                assert= 0 $ :count store
                assert= |hello $ :text typed-message
              :tags $ #{} :twig :type
            %{} 'TestEntry (:name |session-none-fields)
              :code $ quote $ let
                  db app.schema/database
                  session-data app.schema/session
                  shared $ twig-shared db 0
                  projected $ twig-container db session-data shared
                  view $ :session projected
                assert= (Some 0) (:id view)
                assert= None $ :user-id view
                assert= None $ :nickname view
                assert= (Result :ok view)
                  try-parse-cirru-edn-as (format-cirru-edn view) app.schema/SessionView
              :tags $ #{} :client :server :twig :type
            %{} 'TestEntry (:name |session-some-fields)
              :code $ quote $ let
                  user-data $ app.schema/User :id |u1 :name |demo :nickname None :avatar None :password |hash
                  session-data $ app.schema/Session :user-id (Some |u1) :id 1 :nickname (Some |nick) :router (app.schema/Router :name :home :target None) :messages $ {}
                  db $ app.schema/Db :sessions
                    {} $ 1 session-data
                    , :users
                      {} $ |u1 user-data
                      , :boards ({}) :settings $ {}
                  shared $ twig-shared db 0
                  projected $ twig-container db session-data shared
                  view $ :session projected
                assert= (Some 1) (:id view)
                assert= (Some |u1) (:user-id view)
                assert= (Some |nick) (:nickname view)
                assert= (Result :ok view)
                  try-parse-cirru-edn-as (format-cirru-edn view) app.schema/SessionView
              :tags $ #{} :client :server :twig :type
            %{} 'TestEntry (:name |missing-user-retains-session)
              :code $ quote $ let
                  session-data $ app.schema/Session :user-id (Some |missing) :id 1 :nickname None :router (app.schema/Router :name :home :target None) :messages $ {}
                  db $ app.schema/Db :sessions
                    {} $ 1 session-data
                    , :users ({}) :boards ({}) :settings $ {}
                  shared $ twig-shared db 0
                  projected $ twig-container db session-data shared
                  view $ :session projected
                assert= None $ :user projected
                assert= (Some |missing) (:user-id view)
                assert= (Result :ok view)
                  try-parse-cirru-edn-as (format-cirru-edn view) app.schema/SessionView
              :tags $ #{} :client :server :twig :type
        'twig-members $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-members (sessions users)
            filter-map-kv sessions $ fn (sid raw-session)
              fn-type $ Fn Number app.schema/Session $ ->
                MapEntryDecision Number $ Option String
              let
                  session-data $ assert-type raw-session app.schema/Session
                MapEntryDecision :keep sid $ match (:user-id session-data)
                  (:none) None
                  (:some user-id)
                    if-let
                      raw-user $ get users user-id
                      let
                          user-data $ assert-type raw-user app.schema/User
                        Some $ :name user-data
                      , None
          :examples $ []
          :schema $ quote $ Fn (Map Number app.schema/Session) (Map String app.schema/User)
            -> $ Map Number $ Option String
        'twig-shared $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-shared (db record-count)
            SharedTwig :reel-length record-count :attached (AttachedView :type :msg :content "|SOME data") :pages None :members
              twig-members (:sessions db) (:users db)
              , :session-count $ .len $ :sessions db
          :examples $ []
          :schema $ quote $ Fn app.schema/Db Number (-> SharedTwig)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.container
          :require
            app.twig.user :refer $ twig-user
            app.schema :refer $ AttachedView MessageView RouterView SessionView SharedTwig Store
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-user (user-data)
            UserView :name (:name user-data) :id (:id user-data) :nickname (:nickname user-data) :avatar $ :avatar user-data
          :examples $ []
          :schema $ quote $ Fn app.schema/User (-> UserView)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.user
          :require $ app.schema :refer $ UserView
    'app.updater $ %{} 'FileEntry
      :defs $ {} $ 'updater
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn updater (db op sid op-id op-time)
            match op
              (:session/connect) (session/connect db sid op-id op-time)
              (:session/disconnect) (session/disconnect db sid op-id op-time)
              (:session/remove-message data) (session/remove-message db data sid op-id op-time)
              (:user/log-in username password) (user/log-in db username password sid op-id op-time)
              (:user/sign-up username password) (user/sign-up db username password sid op-id op-time)
              (:user/log-out) (user/log-out db sid op-id op-time)
              (:router/change data) (router/change db data sid op-id op-time)
              (:kanban kanban-op) (kanban/apply-kanban db kanban-op sid op-id op-time)
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/DomainOp Number String Number (-> schema/Db)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater
          :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.schema :as schema)
            app.schema :refer $ Op
            respo-message.updater :refer $ update-messages
            app.feature.kanban.updater :as kanban
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn change (db op-data sid op-id op-time)
            if-let
              raw-session $ get (:sessions db) sid
              let
                  session-data $ assert-type raw-session app.schema/Session
                struct-with db $ :sessions $ assoc (:sessions db) sid
                  struct-with session-data $ :router op-data
              , db
          :examples $ []
          :schema $ quote $ Fn app.schema/Db app.schema/Router Number String Number (-> app.schema/Db)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.router
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'connect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect (db sid op-id op-time)
            struct-with db $ :sessions $ assoc (:sessions db) sid
              schema/Session :user-id None :id sid :nickname None :router schema/router :messages $ {}
          :examples $ []
          :schema $ quote $ Fn schema/Db Number String Number (-> schema/Db)
        'disconnect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn disconnect (db sid op-id op-time)
            struct-with db $ :sessions $ dissoc (:sessions db) sid
          :examples $ []
          :schema $ quote $ Fn schema/Db Number String Number (-> schema/Db)
        'remove-message $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-message (db op-data sid op-id op-time)
            if-let
              raw-session $ get (:sessions db) sid
              let
                  session-data $ assert-type raw-session schema/Session
                struct-with db $ :sessions $ assoc (:sessions db) sid
                  struct-with session-data $ :messages $ dissoc (:messages session-data) (:id op-data)
              , db
          :examples $ []
          :schema $ quote $ Fn schema/Db schema/RemoveMessage Number String Number (-> schema/Db)
          :tests $ [] $ %{} 'TestEntry (:name |existing-message-map-callback)
            :code $ quote $ let
                sid 1
                session-data $ app.schema/Session :id sid :user-id None :nickname None :router (app.schema/Router :name :home :target None) :messages $ {}
                  |m1 $ app.schema/Message :id |m1 :text |remove
                  |m2 $ app.schema/Message :id |m2 :text |keep
                db $ app.schema/Db :sessions
                  {} $ sid session-data
                  , :users ({}) :boards ({}) :settings $ {}
                result $ remove-message db (app.schema/RemoveMessage :id |m1) sid |op 0
                raw-session $ .unwrap $ get (:sessions result) sid
                next-session $ assert-type raw-session schema/Session
                next-message $ assert-type
                  .unwrap $ get (:messages next-session) |m2
                  , schema/Message
              assert= None $ get (:messages next-session) |m1
              assert= |keep $ :text next-message
            :tags $ #{} :protocol :server
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.session
          :require $ app.schema :as schema
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'log-in $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-in (db username password sid op-id op-time)
            let
                maybe-user $ find
                  -> (:users db) distinct-values .to-list
                  fn (raw-user)
                    let
                        user-data $ assert-type raw-user app.schema/User
                      = username $ :name user-data
              if-let
                raw-session $ get (:sessions db) sid
                let
                    session-data $ assert-type raw-session app.schema/Session
                  struct-with db $ :sessions $ assoc (:sessions db) sid
                    if-let (raw-user maybe-user)
                      let
                          user-data $ assert-type raw-user app.schema/User
                        if
                          = (md5 password) (:password user-data)
                          struct-with session-data $ :user-id $ Some (:id user-data)
                          struct-with session-data $ :messages $ assoc (:messages session-data) op-id
                            app.schema/Message :id op-id :text $ str "|Wrong password for " username
                      struct-with session-data $ :messages $ assoc (:messages session-data) op-id
                        app.schema/Message :id op-id :text $ str "|No user named: " username
                , db
          :examples $ []
          :schema $ quote $ Fn app.schema/Db String String Number String Number (-> app.schema/Db)
          :tests $ [] $ %{} 'TestEntry (:name |existing-session-callbacks)
            :code $ quote $ let
                sid 1
                session-data $ app.schema/Session :id sid :user-id None :nickname None :router app.schema/router :messages $ {}
                user-data $ app.schema/User :id |user-1 :name |demo :nickname None :avatar None :password $ md5 |secret
                db $ app.schema/Db :sessions
                  {} $ sid session-data
                  , :users
                    {} $ |user-1 user-data
                    , :boards ({}) :settings $ {}
                missing $ log-in db |missing |secret sid |op-missing 0
                wrong $ log-in db |demo |wrong sid |op-wrong 0
                success $ log-in db |demo |secret sid |op-success 0
                missing-session $ assert-type
                  .unwrap $ get (:sessions missing) sid
                  , app.schema/Session
                wrong-session $ assert-type
                  .unwrap $ get (:sessions wrong) sid
                  , app.schema/Session
                success-session $ assert-type
                  .unwrap $ get (:sessions success) sid
                  , app.schema/Session
                missing-message $ assert-type
                  .unwrap $ get (:messages missing-session) |op-missing
                  , app.schema/Message
                wrong-message $ assert-type
                  .unwrap $ get (:messages wrong-session) |op-wrong
                  , app.schema/Message
              assert= "|No user named: missing" $ :text missing-message
              assert= "|Wrong password for demo" $ :text wrong-message
              assert= (Some |user-1) (:user-id success-session)
            :tags $ #{} :protocol :server
        'log-out $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-out (db sid op-id op-time)
            if-let
              raw-session $ get (:sessions db) sid
              let
                  session-data $ assert-type raw-session app.schema/Session
                struct-with db $ :sessions $ assoc (:sessions db) sid
                  struct-with session-data $ :user-id None
              , db
          :examples $ []
          :schema $ quote $ Fn app.schema/Db Number String Number (-> app.schema/Db)
        'sign-up $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sign-up (db username password sid op-id op-time)
            let
                maybe-user $ find
                  -> (:users db) distinct-values .to-list
                  fn (raw-user)
                    let
                        user-data $ assert-type raw-user app.schema/User
                      = username $ :name user-data
              if-let
                raw-session $ get (:sessions db) sid
                let
                    session-data $ assert-type raw-session app.schema/Session
                  if (.some? maybe-user)
                    struct-with db $ :sessions $ assoc (:sessions db) sid
                      struct-with session-data $ :messages $ assoc (:messages session-data) op-id
                        app.schema/Message :id op-id :text $ str "|Name is taken: " username
                    -> db
                      struct-with $ :sessions $ assoc (:sessions db) sid
                        struct-with session-data $ :user-id $ Some op-id
                      struct-with $ :users $ assoc (:users db) op-id
                        app.schema/User :id op-id :name username :nickname (Some username) :password (md5 password) :avatar None
                , db
          :examples $ []
          :schema $ quote $ Fn app.schema/Db String String Number String Number (-> app.schema/Db)
          :tests $ [] $ %{} 'TestEntry (:name |duplicate-user-message-callback)
            :code $ quote $ let
                sid 1
                session-data $ app.schema/Session :id sid :user-id None :nickname None :router app.schema/router :messages $ {}
                user-data $ app.schema/User :id |user-1 :name |demo :nickname None :avatar None :password $ md5 |secret
                db $ app.schema/Db :sessions
                  {} $ sid session-data
                  , :users
                    {} $ |user-1 user-data
                    , :boards ({}) :settings $ {}
                result $ sign-up db |demo |secret sid |op-taken 0
                next-session $ assert-type
                  .unwrap $ get (:sessions result) sid
                  , app.schema/Session
                next-message $ assert-type
                  .unwrap $ get (:messages next-session) |op-taken
                  , app.schema/Message
              assert= "|Name is taken: demo" $ :text next-message
            :tags $ #{} :protocol :server
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.user
          :require $ calcit.std.hash :refer $ md5
    'app.workload.diff-patch $ %{} 'FileEntry
      :defs $ {}
        'DomainOp $ %{} 'CodeEntry
          :doc "|A replayable state transition covering no-op, leaf, insert, remove, reorder, and replacement cases."
          :code $ quote $ defenum DomainOp (:noop) (:set-label String String) (:insert Entity) (:remove String)
            :reorder $ List String
            :replace $ List Entity
          :examples $ []
          :schema $ quote EnumDef
        'Entity $ %{} 'CodeEntry
          :doc "|One deterministic keyed entity used by the workload."
          :code $ quote $ defstruct Entity (:id String) (:rank Number) (:label String)
          :examples $ []
          :schema $ quote StructDef
        'WorkloadInput $ %{} 'CodeEntry
          :doc "|A fixed seed, base state, and deterministic DomainOp sequence."
          :code $ quote $ defstruct WorkloadInput (:seed Number) (:base WorkloadState)
            :ops $ List DomainOp
          :examples $ []
          :schema $ quote StructDef
        'WorkloadState $ %{} 'CodeEntry
          :doc "|Server-side keyed entities plus their explicit presentation order."
          :code $ quote $ defstruct WorkloadState
            :entities $ Map String Entity
            :order $ List String
          :examples $ []
          :schema $ quote StructDef
        'WorkloadStore $ %{} 'CodeEntry
          :doc "|Client projection consumed by data diff and browser rendering."
          :code $ quote $ defstruct WorkloadStore
            :rows $ List Entity
            :count Number
          :examples $ []
          :schema $ quote StructDef
        'apply-domain-op $ %{} 'CodeEntry
          :doc "|Apply one DomainOp without mutating the previous WorkloadState."
          :code $ quote $ defn apply-domain-op (state op)
            match op
              (:noop) state
              (:set-label id label)
                match
                  get (:entities state) id
                  (:some entity)
                    WorkloadState :order (:order state) :entities $ assoc (:entities state) id $ struct-with entity (:label label)
                  (:none) state
              (:insert raw-entity)
                let
                    entity $ assert-type raw-entity Entity
                    entity-id $ :id entity
                    next-entities $ assoc (:entities state) entity-id entity
                    next-order $ append (:order state) entity-id
                  WorkloadState :entities next-entities :order next-order
              (:remove id)
                WorkloadState :entities
                  dissoc (:entities state) id
                  , :order $ filter (:order state)
                    fn (item-id) (not= item-id id)
              (:reorder order)
                WorkloadState :entities (:entities state) :order order
              (:replace entities)
                WorkloadState :entities (entities-by-id entities) :order $ map entities $ fn (raw-entity)
                  let
                      entity $ assert-type raw-entity Entity
                    :id entity
          :examples $ []
          :schema $ quote $ Fn WorkloadState DomainOp (-> WorkloadState)
          :tags $ #{} :scaffold
        'entities-by-id $ %{} 'CodeEntry (:doc "|Index an entity list by its stable identifier.")
          :code $ quote $ defn entities-by-id (entities)
            .foldl entities ({})
              fn (acc entity)
                fn-type $ Fn (Map String Entity) Entity $ -> (Map String Entity)
                assoc acc (:id entity) entity
          :examples $ []
          :schema $ quote $ Fn (List Entity)
            -> $ Map String Entity
          :tags $ #{} :scaffold
        'entity-id $ %{} 'CodeEntry
          :doc "|Derive a stable entity key from the fixed seed and index."
          :code $ quote $ defn entity-id (seed index) (str |entity- seed |- index)
          :examples $ []
          :schema $ quote $ Fn Number Number (-> String)
          :tags $ #{} :scaffold
        'main! $ %{} 'CodeEntry
          :doc "|Provide a side-effect-free entry for deterministic workload code generation."
          :code $ quote $ defn main! ()
            let
                sample $ workload-store->twig-val $ project-state
                  :base $ make-workload-input 1 1
                changes $ diff-twig-val sample sample
                frame $ format-patch-frame changes
              parse-patch-frame frame
              try-patch-twig-val sample changes
              , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit)
          :tags $ #{} :scaffold
        'make-entity $ %{} 'CodeEntry (:doc "|Construct one deterministic typed entity.")
          :code $ quote $ defn make-entity (seed index)
            Entity :id (entity-id seed index) :rank index :label $ str |item- seed |- index
          :examples $ []
          :schema $ quote $ Fn Number Number (-> Entity)
          :tags $ #{} :scaffold
        'make-workload-input $ %{} 'CodeEntry
          :doc "|Construct a deterministic workload of the requested size and seed."
          :code $ quote $ defn make-workload-input (size seed)
            let
                entities $ map (range size)
                  fn (index) (make-entity seed index)
                order $ map entities $ fn (raw-entity)
                  let
                      entity $ assert-type raw-entity Entity
                    :id entity
                base $ WorkloadState :entities (entities-by-id entities) :order order
                inserted $ make-entity seed size
                inserted-id $ :id inserted
                extended-order $ append order inserted-id
                removed-id $ entity-id seed 1
                trimmed-order $ dissoc extended-order 1
                reordered $ reverse trimmed-order
                replacement $ map (range size)
                  fn (index)
                    make-entity (inc seed) index
                ops $ [] (DomainOp :noop)
                  DomainOp :set-label (entity-id seed 0) |updated
                  DomainOp :insert inserted
                  DomainOp :remove removed-id
                  DomainOp :reorder reordered
                  DomainOp :replace replacement
              WorkloadInput :seed seed :base base :ops ops
          :examples $ []
          :schema $ quote $ Fn Number Number (-> WorkloadInput)
          :tags $ #{} :scaffold
          :tests $ [] $ %{} 'TestEntry (:name |deterministic-shape)
            :code $ quote $ let
                input-data $ make-workload-input 4 794
                base-state $ :base input-data
                operations $ :ops input-data
              assert= 4 $ .len $ :order base-state
              assert= 6 $ .len operations
            :tags $ #{} :client
        'project-state $ %{} 'CodeEntry
          :doc "|Project ordered keyed entities into the client WorkloadStore."
          :code $ quote $ defn project-state (state)
            let
                rows $ map (:order state)
                  fn (id)
                    .unwrap $ get (:entities state) id
              WorkloadStore :rows rows :count $ .len rows
          :examples $ []
          :schema $ quote $ Fn WorkloadState (-> WorkloadStore)
          :tags $ #{} :scaffold
        'replay-domain-ops $ %{} 'CodeEntry
          :doc "|Replay the same DomainOp sequence against a WorkloadState."
          :code $ quote $ defn replay-domain-ops (state ops)
            match (destruct-list ops)
              (:none) state
              (:some op remaining)
                recur (apply-domain-op state op) remaining
          :examples $ []
          :schema $ quote $ Fn WorkloadState (List DomainOp) (-> WorkloadState)
          :tags $ #{} :scaffold
          :tests $ [] $ %{} 'TestEntry (:name |deterministic-replay)
            :code $ quote $ let
                input-data $ make-workload-input 4 794
                final-state $ replay-domain-ops (:base input-data) (:ops input-data)
                final-store $ project-state final-state
                raw-first-row $ .unwrap $ nth (:rows final-store) 0
                first-row $ assert-type raw-first-row Entity
              assert= 4 $ :count final-store
              assert= |entity-795-0 $ :id first-row
            :tags $ #{} :client
        'workload-ref! $ %{} 'CodeEntry
          :doc "|Stable no-op ref callback used to detect unexpected ref churn at the browser FFI boundary."
          :code $ quote $ defn workload-ref! (_target) &unit
          :examples $ []
          :schema $ quote $ Fn respo.dom/DomElement (-> Unit) (:features :js-ffi)
          :tags $ #{} :scaffold
        'workload-store->twig-val $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn workload-store->twig-val (store)
            let
                row-vals $ .map (:rows store)
                  fn (e)
                    fn-type $ Fn Entity $ -> TwigVal
                    TwigVal :map $ []
                      twig-entry-tag |id $ TwigVal :string $ :id e
                      twig-entry-tag |label $ TwigVal :string $ :label e
                      twig-entry-tag |rank $ TwigVal :number $ :rank e
              TwigVal :map $ []
                twig-entry-tag |rows $ TwigVal :list row-vals
                twig-entry-tag |count $ TwigVal :number $ :count store
          :examples $ []
          :schema $ quote $ Fn WorkloadStore (-> TwigVal)
        'workload-view $ %{} 'CodeEntry
          :doc "|Render keyed rows plus stable focus and listener probes for browser checks."
          :code $ quote $ defn workload-view (store)
            div
              {} $ :class-name |workload-root
              input $ {} (:id |workload-focus-probe) (:value |focus-probe) (:ref workload-ref!)
                :on-input $ fn (_event _dispatch!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn app.schema/Op (-> Unit) (:features :io :state)
                    -> Unit
                  , &unit
              list->
                {} $ :class-name |workload-rows
                map (:rows store)
                  fn (raw-entity)
                    fn-type $ Fn Entity $ -> (Tuple String respo.schema/Element)
                    let
                        entity $ assert-type raw-entity Entity
                      [] (:id entity)
                        div $ {} (:class-name |workload-row)
                          :data-name $ :id entity
                          :inner-text $ str (:rank entity) |: $ :label entity
          :examples $ []
          :schema $ quote $ Fn WorkloadStore (-> respo.schema/Element)
          :tags $ #{} :scaffold
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.workload.diff-patch
          :require
            respo.core :refer $ div input list->
            recollect.edn-diff :refer $ TwigVal TwigEntry TwigKey TwigChange twig-entry-tag diff-twig-val try-patch-twig-val format-patch-frame parse-patch-frame

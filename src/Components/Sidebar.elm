module Components.Sidebar exposing (Model, Msg, init, update, updateActiveLink, view) 

import Html exposing ( Html
                     , div
                     , a
                     , text
                     , ul, li
                     , hr
                     , i
                     )
import Html.Attributes exposing ( class
                                , href
                                )
import Html.Events exposing (onClick)
import Common exposing (Link)
import Utils exposing (isJust)


type alias Model =
    { links : List Link
    }


linksPartial : List (Bool -> Link) 
linksPartial = [ Link "/" 
               , Link "/projects"
               , Link "/blog" 
               , Link "/resources"
               , Link "/socials" 
               ]
    
-- init 
init : String -> Model
init str =
    { links = (List.map (\partial -> partial ((partial False).link == str)) linksPartial )}

-- update
type Msg = ChangeActiveLink String

update : Msg -> Model -> (Model, Cmd Msg)
update msg model =
    case msg of
        ChangeActiveLink link ->
            ( { model | links = (List.map (\partial -> partial ((partial False).link == link)) linksPartial) }
            , Cmd.none
            )

-- view
view : Model -> Html Msg
view model =
    let
       listItems  = model.links
                        |> List.map (linkToHtml)
                        |> List.filter isJust
                        |> List.map (Maybe.withDefault (text ""))

    in 
    div [ Html.Attributes.class "sidebar"] [ ul [ Html.Attributes.class "sidebar-links" ] listItems ]   


-- public helpers
updateActiveLink : String -> (Model, Cmd Msg)
updateActiveLink link
    = update (ChangeActiveLink link) { links = [] }

-- internal
linkToHtml : Link -> Maybe (Html Msg)
linkToHtml link =
    let
        listClass = "sidebar-link-item" ++
                      if link.current then
                          " current-sidebar-link-item"
                      else
                          ""
        center = (5, 5)
        radius = 2
        toHtml = \desc -> li [ Html.Attributes.class listClass ] [ a [ href link.link, onClick (ChangeActiveLink link.link) ] [ text desc ]
                                                 -- , hr [ class "sidebar-link-item-sep" ] []
                                                  , i [ class "fa fa-circle sidebar-node" ] []
                                                  ]
                                                
    in
        Maybe.map toHtml (linkToDesc link.link)
            

linkToDesc : String -> Maybe String
linkToDesc link =
    let
       path = String.split "/" link  
    in
    case path of
        "" :: [""] -> Just "about"
        "" :: ["projects"] -> Just "projects"
        "" :: ["blog"] -> Just "write-ups"
        "" :: ["resources"] -> Just "links"
        "" :: ["socials"] -> Just "find me"
        "" :: paths -> Just (String.join "/" paths)
        _ -> Nothing 
    

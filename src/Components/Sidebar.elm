module Components.Sidebar exposing (view, init, Model) 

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
import Common exposing (Msg, Link)
import Utils exposing (isJust)


type alias Model =
    { links : List Link
    }

init : Model
init =
    { links = [ Link "/" True
              , Link "/projects" False
              , Link "/blog" False
              , Link "/resources" False
              ]
     }

view : Model -> Html Msg
view model =
    let
       listItems  = model.links
                        |> List.map (linkToHtml)
                        |> List.filter isJust
                        |> List.map (Maybe.withDefault (text ""))

    in 
    div[ Html.Attributes.class "sidebar"] [ ul [ Html.Attributes.class "sidebar-links" ] listItems ]   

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
        toHtml = \desc -> li [ Html.Attributes.class listClass ] [ a [ href link.link] [ text desc ]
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
        "" :: paths -> Just ("🗏 /" ++ String.join "/" paths)
        _ -> Nothing 
    

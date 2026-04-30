module Components.Sidebar exposing (view, init, Model) 

import Html exposing ( Html
                     , div
                     , a
                     , text
                     , ul, li
                     , hr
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
    div[ class "sidebar"] [ ul [ class "sidebar-links" ] listItems ]   

linkToHtml : Link -> Maybe (Html Msg)
linkToHtml link =
    let
        listClass = "sidebar-link-item" ++
                      if link.current then
                          " current-sidebar-link-item"
                      else
                          ""
        toHtml = \desc -> li [ class listClass ] [ a [ href link.link] [ text desc ]
                                                 , hr [ class "sidebar-link-item-sep" ] []
                                                 ]
    in
        Maybe.map toHtml (linkToDesc link.link)
            

linkToDesc : String -> Maybe String
linkToDesc link =
    let
       path = String.split "/" link  
    in
    case path of
        "" :: [""] -> Just "/αbout"
        "" :: ["projects"] -> Just "/𝛛rojects"
        "" :: ["blog"] -> Just "/ωrite-ups"
        "" :: ["resources"] -> Just "/λinks"
        "" :: paths -> Just ("🗏 /" ++ String.join "/" paths)
        _ -> Nothing 
    

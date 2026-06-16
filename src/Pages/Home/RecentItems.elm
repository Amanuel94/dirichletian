module Pages.Home.RecentItems exposing (view)
import Html exposing (Html, div, text)
import Html.Attributes exposing (class)

view : List String -> Html msg 
view items =
    div [class "home_recent"]( items
                                   |> List.map (List.singleton << text)
                                   |> List.map (div [ class "home_recent_item" ])
                             )



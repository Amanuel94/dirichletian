module Pages.Home.RecentItems exposing (view)
import Html exposing (Html, div, text)
import Html.Attributes exposing (class)
-- import Common exposing (Msg)
import Pages.Home.Common exposing (Model)

view : Model -> Html msg 
view model =
    div [class "home_recent"]( model.recentItems
                                   |> List.map (List.singleton << text)
                                   |> List.map (div [ class "home_recent_item" ])
                             )



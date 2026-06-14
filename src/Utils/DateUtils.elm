module Utils.DateUtils exposing (..)

formatDateSimple : ( Int, Int, Int ) -> String
formatDateSimple ( year, month, day ) =
    let
        monthStr =
            [ "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" ]
                |> List.drop (month - 1)
                |> List.head
                |> Maybe.withDefault "?"
    in
    monthStr ++ " " ++ String.fromInt day ++ ", " ++ String.fromInt year


parseDate : String -> Maybe ( Int, Int, Int )
parseDate str =
    case String.split "-" str of
        [ y, m, d ] ->
            Maybe.map3 (\a b c -> ( a, b, c ))
                (String.toInt y)
                (String.toInt m)
                (String.toInt d)

        _ ->
            Nothing


formatYmd : String -> String
formatYmd ymd =
    case parseDate ymd of
        Just date ->
            formatDateSimple date

        Nothing ->
            ymd

module Utils.LruCache exposing (..)

-- Implementation of LRU cache to prevent re-fetching content that was
-- recently fetched

type Node k v =
    Node 
        { key : Maybe k
        , val : Maybe v
        , nxt : Maybe (Node k v)
        }

type alias Cache k v =
    { head : Node k v
    , tail : Node k v
    , size : Int
    , maxSize : Int
    }

init : Int -> Cache k v
init maxSize =
    Cache
        Nothing
            Nothing 0 maxSize

add : k -> v -> Cache k v -> Cache k v 
add key value cache =
    let
        maybeTail =  Just ( Node { key = key
                                   , val = value
                                   , nxt = cache.tail
                                   }
                          )
    in
      { cache | tail = maybeTail
      , head = if cache.size == 0 then
                   maybeTail
               else if cache.size < cache.maxSize then
                   cache.head
               else
                  cache.head
                      |> Maybe.andThen (\(Node r) -> r.nxt)
                                       
                               
                   
      , size = min (cache.size + 1) cache.maxSize
      }
              
top : Cache k v -> ( Maybe v )
top cache
    = cache.tail
        |> Maybe.map (\(Node n) -> n.val)

-- internals

    


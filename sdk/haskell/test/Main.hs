module Main (main) where

import Control.Exception (try)
import Control.Monad (forM, forM_, unless)
import qualified Data.Aeson as Aeson
import qualified Data.Aeson.Key as Key
import qualified Data.Aeson.KeyMap as KeyMap
import qualified Data.ByteString.Lazy as Bytes
import qualified Data.Map as Map
import qualified Data.Text as Text
import qualified Data.Text.IO as Text
import qualified Data.Vector as Vector
import System.Directory (createDirectoryIfMissing)
import System.Environment (setEnv)
import System.Exit (exitFailure)
import System.FilePath (takeDirectory, (</>))
import System.IO.Temp (withSystemTempDirectory)
import Toml (Table' (..), Value, Value' (..))
import Toolfile (ToolfileError, load)

data Case = Case String (Map.Map FilePath Text.Text) FilePath (Maybe Aeson.Value) Bool

instance Aeson.FromJSON Case where
  parseJSON = Aeson.withObject "case" $ \o ->
    Case <$> o Aeson..: Key.fromString "name" <*> o Aeson..: Key.fromString "files" <*> o Aeson..: Key.fromString "dir"
      <*> o Aeson..:? Key.fromString "expected" <*> (maybe False id <$> o Aeson..:? Key.fromString "error")

json :: Value -> Aeson.Value
json value = case value of
  Integer' _ n -> Aeson.toJSON n
  Bool' _ b -> Aeson.Bool b
  Text' _ t -> Aeson.String t
  List' _ each -> Aeson.Array (Vector.fromList (map json each))
  Table' _ (MkTable entries) -> object (fmap snd entries)
  other -> error ("unexpected " <> show other)

object :: Map.Map Text.Text Value -> Aeson.Value
object = Aeson.Object . KeyMap.fromMapText . fmap json

main :: IO ()
main = do
  cases <- either fail pure . Aeson.eitherDecode =<< Bytes.readFile ("../../tests/cases.json")
  failures <- forM cases $ \(Case name files dir expected isError) ->
    withSystemTempDirectory "toolfile" $ \root -> do
      forM_ (Map.toList files) $ \(path, text) -> do
        createDirectoryIfMissing True (takeDirectory (root </> path))
        Text.writeFile (root </> path) text
      createDirectoryIfMissing True (root </> "home")
      createDirectoryIfMissing True (root </> dir)
      setEnv "HOME" (root </> "home")
      result <- try (load (root </> dir)) :: IO (Either ToolfileError (Map.Map Text.Text Value))
      let ok = case (result, isError) of
            (Left _, True) -> True
            (Right got, False) -> Just (object got) == expected
            _ -> False
      unless ok $ putStrLn ("FAIL " <> name <> ": " <> either show (show . object) result)
      pure (not ok)
  let failed = length (filter id failures)
  putStrLn (show (length cases - failed) <> "/" <> show (length cases) <> " cases pass")
  unless (failed == 0) exitFailure

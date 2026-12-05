-- | Reads the .toolfile settings that apply to a directory, as SPEC.md in
-- <https://github.com/toolfile/toolfile> defines them.
module Toolfile (load, ToolfileError (..), fileName) where

import Control.Exception (Exception, throwIO)
import Control.Monad (foldM)
import Data.Map (Map)
import qualified Data.Map as Map
import qualified Data.Text as Text
import qualified Data.Text.IO as Text
import System.Directory (canonicalizePath, doesFileExist, getHomeDirectory)
import System.FilePath (takeDirectory, (</>))
import Toml (Table' (..), Value, Value' (..), forgetTableAnns, parse, valueType)

-- | The name of a toolfile.
fileName :: FilePath
fileName = ".toolfile"

-- | A toolfile that could not be parsed, or that holds a value SPEC.md refuses.
newtype ToolfileError = ToolfileError String deriving (Show)

instance Exception ToolfileError

-- | The settings for a directory: every .toolfile from it up to the home
-- directory (or the root), over ~/.toolfile, merged so that the nearest file
-- wins.
load :: FilePath -> IO (Map Text.Text Value)
load dir = do
  home <- canonicalizePath =<< getHomeDirectory
  start <- canonicalizePath dir
  let dirs = walk home start
      files = (home </> fileName, True) : [(each </> fileName, False) | each <- reverse dirs]
  foldM (step home) Map.empty files
  where
    step _ merged (file, isUser) = do
      exists <- doesFileExist file
      if not exists
        then pure merged
        else do
          table <- parseFile file
          -- SPEC.md rule 17: issue_tracker belongs to a repository
          let kept = if isUser then Map.delete (Text.pack "issue_tracker") table else table
          pure (merge merged kept)

-- Directories from the start up to the home directory, which is left out, or
-- up to the root.
walk :: FilePath -> FilePath -> [FilePath]
walk home current
  | current == home = []
  | parent == current = [current]
  | otherwise = current : walk home parent
  where
    parent = takeDirectory current

parseFile :: FilePath -> IO (Map Text.Text Value)
parseFile file = do
  text <- Text.readFile file
  case parse text of
    Left err -> throwIO (ToolfileError (file <> ": " <> err))
    Right table -> do
      let MkTable entries = forgetTableAnns table
          values = fmap snd entries
      mapM_ (check file) values
      pure values

check :: FilePath -> Value -> IO ()
check file value = case value of
  Integer' _ _ -> pure ()
  Bool' _ _ -> pure ()
  Text' _ _ -> pure ()
  List' _ each -> mapM_ (check file) each
  Table' _ (MkTable entries) -> mapM_ (check file . snd) entries
  _ -> throwIO (ToolfileError (file <> ": a " <> valueType value <> " value is not allowed; use a string"))

merge :: Map Text.Text Value -> Map Text.Text Value -> Map Text.Text Value
merge = Map.unionWith pick
  where
    pick (Table' _ (MkTable below)) (Table' _ (MkTable above)) =
      Table' () (MkTable (Map.unionWith (\(_, b) (_, a) -> ((), pick b a)) below above))
    pick _ above = above

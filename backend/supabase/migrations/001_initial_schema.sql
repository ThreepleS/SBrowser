-- ============================================================
-- SBrowser — Supabase Database Schema
-- ============================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ── Users profile (extends auth.users) ──────────────────────
CREATE TABLE public.profiles (
  id          UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT,
  avatar_url  TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- Auto-create profile on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name, avatar_url)
  VALUES (NEW.id, NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'avatar_url');
  RETURN NEW;
END;
$$;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ── Browser Tabs ─────────────────────────────────────────────
CREATE TABLE public.tabs (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id         UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  device_id       TEXT,                        -- which device opened this tab
  url             TEXT NOT NULL,
  title           TEXT DEFAULT '',
  favicon         TEXT,
  thumbnail       TEXT,
  is_pinned       BOOLEAN DEFAULT FALSE,
  is_muted        BOOLEAN DEFAULT FALSE,
  scroll_position FLOAT DEFAULT 0,
  last_visited    TIMESTAMPTZ DEFAULT NOW(),
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Auto-update updated_at
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$;

CREATE TRIGGER tabs_updated_at BEFORE UPDATE ON public.tabs
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ── Bookmarks ────────────────────────────────────────────────
CREATE TABLE public.bookmarks (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  url         TEXT NOT NULL,
  title       TEXT DEFAULT '',
  favicon     TEXT,
  folder      TEXT DEFAULT 'root',
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ── History ──────────────────────────────────────────────────
CREATE TABLE public.history (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  device_id   TEXT,
  url         TEXT NOT NULL,
  title       TEXT DEFAULT '',
  favicon     TEXT,
  visited_at  TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX history_user_visited ON public.history(user_id, visited_at DESC);

-- ── Shared Clipboard ─────────────────────────────────────────
CREATE TABLE public.clipboard (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  device_id   TEXT NOT NULL,
  content     TEXT NOT NULL,
  content_type TEXT DEFAULT 'text',            -- text | url | image
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);

-- Only one clipboard per user+device
CREATE UNIQUE INDEX clipboard_user_device ON public.clipboard(user_id, device_id);

-- ── Settings ─────────────────────────────────────────────────
CREATE TABLE public.settings (
  user_id         UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  theme           TEXT DEFAULT 'dark',         -- dark | light | system
  search_engine   TEXT DEFAULT 'google',
  homepage        TEXT DEFAULT 'about:blank',
  language        TEXT DEFAULT 'ru',
  ai_enabled      BOOLEAN DEFAULT TRUE,
  ad_block        BOOLEAN DEFAULT TRUE,
  data            JSONB DEFAULT '{}'::jsonb,   -- flexible settings blob
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ── AI Chat History ──────────────────────────────────────────
CREATE TABLE public.ai_chats (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  tab_url     TEXT,                             -- chat context: which page
  role        TEXT NOT NULL,                   -- user | assistant
  content     TEXT NOT NULL,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- Row Level Security (RLS) — users can only see their own data
-- ============================================================

ALTER TABLE public.tabs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookmarks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clipboard ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_chats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Tabs: own rows only
CREATE POLICY "tabs_own" ON public.tabs
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Bookmarks: own rows only
CREATE POLICY "bookmarks_own" ON public.bookmarks
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- History: own rows only
CREATE POLICY "history_own" ON public.history
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Clipboard: own rows only
CREATE POLICY "clipboard_own" ON public.clipboard
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Settings: own row only
CREATE POLICY "settings_own" ON public.settings
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- AI chats: own rows only
CREATE POLICY "ai_chats_own" ON public.ai_chats
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Profile: view own, update own
CREATE POLICY "profiles_own" ON public.profiles
  FOR ALL USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- ============================================================
-- Enable Realtime for Continuity sync
-- ============================================================
ALTER PUBLICATION supabase_realtime ADD TABLE public.tabs;
ALTER PUBLICATION supabase_realtime ADD TABLE public.clipboard;

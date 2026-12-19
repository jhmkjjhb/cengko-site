-- 工作台连接信息：每行 = 一台已分给客户的 Mac mini 的 UU 设备码和验证码。
-- 客户登录后只能读到分给自己、且未过期的那一行；客户不能写。
-- 门店在 Supabase 表格编辑器里填（管理权限不受限制）。填 customer_email 即可，自动换成客户账号。
-- 在 SQL Editor 执行，可重复执行。
CREATE TABLE IF NOT EXISTS public.host_access(
 host_id text PRIMARY KEY,
 customer_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
 customer_email text,
 uu_device text NOT NULL,
 uu_code text NOT NULL,
 expires_on date,
 updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION public._host_access_fill()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,auth,pg_temp AS $$
BEGIN
 NEW.host_id:=trim(NEW.host_id);NEW.uu_device:=trim(NEW.uu_device);NEW.uu_code:=trim(NEW.uu_code);
 IF nullif(trim(NEW.customer_email),'') IS NOT NULL
    AND (TG_OP='INSERT' OR NEW.customer_email IS DISTINCT FROM OLD.customer_email OR NEW.customer_id IS NULL) THEN
  SELECT id INTO NEW.customer_id FROM auth.users WHERE lower(email)=lower(trim(NEW.customer_email));
  IF NEW.customer_id IS NULL THEN RAISE EXCEPTION '找不到注册邮箱为 % 的客户，请先让客户在官网注册', NEW.customer_email; END IF;
 END IF;
 IF NEW.customer_id IS NULL THEN RAISE EXCEPTION '请填写客户注册邮箱 customer_email'; END IF;
 NEW.customer_email:=(SELECT email FROM auth.users WHERE id=NEW.customer_id);
 NEW.updated_at:=now();
 RETURN NEW;
END;$$;
REVOKE ALL ON FUNCTION public._host_access_fill() FROM PUBLIC;
DROP TRIGGER IF EXISTS host_access_fill ON public.host_access;
CREATE TRIGGER host_access_fill BEFORE INSERT OR UPDATE ON public.host_access FOR EACH ROW EXECUTE FUNCTION public._host_access_fill();

ALTER TABLE public.host_access ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.host_access FROM anon, authenticated;
GRANT SELECT ON public.host_access TO authenticated;
DROP POLICY IF EXISTS host_access_own ON public.host_access;
CREATE POLICY host_access_own ON public.host_access FOR SELECT TO authenticated
 USING (customer_id=auth.uid() AND (expires_on IS NULL OR expires_on>=current_date));

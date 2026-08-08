local _M = {}

local cjson = require "cjson"
local resty_openidc = require "resty.openidc"

local oidc = {
   redirect_uri = "https://wapnmr.fr/maggot/redirect_uri",
   discovery = "https://authentification.preproduction.inrae.fr/.well-known/openid-configuration",
   client_id = "MAGGOT-TEST-WAPNMR",
   client_secret = "ee7856785678fjdkfjsdkfjsdklfjsdklfjsdklfjkvnsdkfjzeijdkvhjsdjkfsdkfjkds",
   scope = "openid profile email supannEntiteAffectation",
   redirect_uri_scheme = "https",
   logout_path = "/maggot/logout",
   redirect_after_logout_uri = "https://authentification.preproduction.inrae.fr/oauth2/logout?client_id=MAGGOT-TEST-WAPNMR",
   ip_name = "INRAE_PREPROD"
}

function _M.authenticate()
   if ngx.req.get_headers()["API-KEY"] ~= nil then
      local opts = {
         discovery = oidc.discovery,
         client_id = oidc.client_id,
         client_secret = oidc.client_secret,
         session_contents = {id_token=true},
         ssl_verify = "no"
      }
      -- call bearer_jwt_verify for OAuth 2.0 JWT validation
      local res, err = require("resty.openidc").bearer_jwt_verify(opts)
      if err then
         ngx.status = 403
         ngx.exit(ngx.HTTP_FORBIDDEN)
      end
   else
      local opts = {
         redirect_uri = oidc.redirect_uri,
         discovery = oidc.discovery,
         client_id = oidc.client_id,
         client_secret = oidc.client_secret,
         scope = oidc.scope,
         access_token_expires_leeway = 1800,
         renew_access_token_on_expiry = false,
         redirect_uri_scheme = oidc.redirect_uri_scheme²,
         logout_path = oidc.logout_path,
         revoke_tokens_on_logout = true,
         redirect_after_logout_uri = oidc.redirect_after_logout_uri²,
         redirect_after_logout_with_id_token_hint = false,
         session_contents = {id_token=true, access_token=true},
         session_store = shared_dict_session_store("session_cache_realm2"),
         ssl_verify = "no"
      }
      -- ngx.DEBUG = ngx.STDERR
      local res, err, target_url, session = resty_openidc.authenticate(opts,nil,nil,{name=opts.client_id, audience=opts.client_id})
      if err then
         ngx.status = 403
         ngx.exit(ngx.HTTP_FORBIDDEN)
      end
      local token = cjson.encode(session:get("id_token"))
      local jw_token = 'XX.' .. ngx.encode_base64(token) .. '.XX'
      ngx.req.set_header("Authorization", "Bearer " .. jw_token)
      ngx.req.set_header("ID_Token", res.access_token)
      ngx.req.set_header("IP_NAME", oidc.ip_name)
   end
end

return _M

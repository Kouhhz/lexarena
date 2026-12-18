revoke all on function public.lexarena_register(text, text, text) from public, authenticated;
revoke all on function public.lexarena_login(text, text, text) from public, authenticated;
revoke all on function public.lexarena_get_account(text) from public, authenticated;
revoke all on function public.lexarena_save_state(text, jsonb) from public, authenticated;
revoke all on function public.lexarena_logout(text) from public, authenticated;
revoke all on function public.lexarena_get_leaderboard() from public, authenticated;

grant execute on function public.lexarena_register(text, text, text) to anon;
grant execute on function public.lexarena_login(text, text, text) to anon;
grant execute on function public.lexarena_get_account(text) to anon;
grant execute on function public.lexarena_save_state(text, jsonb) to anon;
grant execute on function public.lexarena_logout(text) to anon;
grant execute on function public.lexarena_get_leaderboard() to anon;

notify pgrst, 'reload schema';

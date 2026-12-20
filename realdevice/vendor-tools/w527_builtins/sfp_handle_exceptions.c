/* 旧版 compiler-rt 软浮点异常回调，Android 12 GSI 的 builtins 不再导出 */
void __sfp_handle_exceptions(int exceptions)
{
	(void)exceptions;
}

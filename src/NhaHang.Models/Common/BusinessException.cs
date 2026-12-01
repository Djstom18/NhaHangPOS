namespace NhaHang.Models.Common;

public class BusinessException : Exception
{
    public int StatusCode { get; }
    public string? SqlState { get; }

    public BusinessException(int statusCode, string message, string? sqlState = null, Exception? innerException = null)
        : base(message, innerException)
    {
        StatusCode = statusCode;
        SqlState = sqlState;
    }
}

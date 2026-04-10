namespace Shared.Domain.Common;

/// <summary>
/// Clase base para todos los servicios de aplicación.
///
/// DECISIÓN ARQUITECTÓNICA:
/// Los servicios de aplicación son los orquestadores: coordinan repositorios,
/// aplican reglas de negocio, y devuelven resultados envueltos en ServiceResult
/// para comunicar éxito/error a la capa UI de forma uniforme.
///
/// Los ViewModels NO llaman repositorios directamente — solo llaman servicios.
/// Esto garantiza que toda la lógica de negocio esté en un solo lugar.
/// </summary>
public abstract class ServiceBase
{
    /// <summary>
    /// Ejecuta una operación y captura excepciones de forma centralizada.
    /// Evita bloques try-catch repetidos en cada servicio.
    /// </summary>
    protected async Task<ServiceResult<T>> ExecuteAsync<T>(Func<Task<T>> operation)
    {
        try
        {
            var result = await operation();
            return ServiceResult<T>.Ok(result);
        }
        catch (Exception ex)
        {
            // En producción: loguear aquí con ILogger
            return ServiceResult<T>.Fail(ex.Message);
        }
    }

    protected async Task<ServiceResult> ExecuteAsync(Func<Task> operation)
    {
        try
        {
            await operation();
            return ServiceResult.Ok();
        }
        catch (Exception ex)
        {
            return ServiceResult.Fail(ex.Message);
        }
    }
}

// =========================================================
// VALUE OBJECTS: ServiceResult
// =========================================================

/// <summary>
/// Resultado tipado de una operación de servicio.
/// DECISIÓN: En lugar de lanzar excepciones al ViewModel, encapsulamos
/// el resultado (éxito + dato, o fallo + mensaje de error).
/// El ViewModel solo verifica IsSuccess y muestra el mensaje al usuario.
/// </summary>
public class ServiceResult<T>
{
    public bool IsSuccess { get; private set; }
    public T? Data { get; private set; }
    public string ErrorMessage { get; private set; } = string.Empty;

    public static ServiceResult<T> Ok(T data) => new()
    {
        IsSuccess = true,
        Data = data
    };

    public static ServiceResult<T> Fail(string error) => new()
    {
        IsSuccess = false,
        ErrorMessage = error
    };
}

/// <summary>Resultado sin dato (para operaciones void).</summary>
public class ServiceResult
{
    public bool IsSuccess { get; private set; }
    public string ErrorMessage { get; private set; } = string.Empty;

    public static ServiceResult Ok() => new() { IsSuccess = true };

    public static ServiceResult Fail(string error) => new()
    {
        IsSuccess = false,
        ErrorMessage = error
    };
}

/*---------------------------------------------------------------------------------------------
 *  Copyright (c) wlvyr. All rights reserved.
 *  Licensed under the MIT License. See License.txt in the project root for license information.
 *--------------------------------------------------------------------------------------------*/

namespace Wlvyr.Common;

public class Result
{
    protected ResultStatus _status = ResultStatus.Fail;
    protected List<string> _errors = new();

    public Result(ResultStatus status)
    {
        _status = status;
    }

    public Result(string error) : this(ResultStatus.Fail)
    {
        this._errors.Add(error);
    }

    public Result(List<string> errors) : this(ResultStatus.Fail)
    {
        this._errors = errors;
    }

    public IReadOnlyList<string> Errors => _errors;

    public bool IsSuccessful => _status == ResultStatus.Success && !this.Errors.Any();

    public string Error
    {
        get
        {
            return string.Join(", ", this.Errors);
        }
    }

    public static Result Successful()
    {
        return new Result(ResultStatus.Success);
    }

    public static Result Failed()
    {
        return new Result(ResultStatus.Fail);
    }

    public static Result Failed(string error)
    {
        return new Result(error);
    }

    public static Result Failed(List<string> errors)
    {
        return new Result(errors);
    }
}

public class Result<T> : Result
{
    public Result(ResultStatus status, T? data = default) : base(status)
    {
        this.Data = data;
    }

    public Result(ResultStatus status) : base(status) { }

    public Result(List<string> errors, T? data = default) : base(errors)
    {
        this.Data = data;
    }

    public Result(string error, T? data = default) : base(error)
    {
        this.Data = data;
    }

    public T? Data { get; init; }

    public new static Result<T> Successful()
    {
        return new Result<T>(ResultStatus.Success);
    }

    public static Result<T> Successful(T data)
    {
        return new Result<T>(ResultStatus.Success, data);
    }

    public new static Result<T> Failed()
    {
        return new Result<T>(ResultStatus.Fail);
    }

    public static Result<T> Failed(T data)
    {
        return new Result<T>(ResultStatus.Fail, data);
    }

    public new static Result<T> Failed(string error)
    {
        return new Result<T>(error);
    }

    public new static Result<T> Failed(List<string> errors)
    {
        return new Result<T>(errors);
    }

    public static Result<T> Failed(string error, T data)
    {
        return new Result<T>(error, data);
    }

    public static Result<T> Failed(List<string> errors, T data)
    {
        return new Result<T>(errors, data);
    }
}
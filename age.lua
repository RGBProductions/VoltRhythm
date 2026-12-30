-- California AB1043 + AB1856 compliant code
-- libage source code available upon request - rgb@rgbproductions.dev

local ffi = require "ffi"

local S,age = pcall(ffi.load, "libage")
if not S then
    print("Can't get age range library! Library is probably missing!")
    print(age)

    Age = {}

    function Age.GetAgeSignal()
        return false, "library was not loaded"
    end

    return
end

ffi.cdef([[

typedef struct AgeSignal {
    bool succeeded;
    const char *error;
    int32_t low;
    int32_t high;
} AgeSignal;

void TryGetAgeSignal(AgeSignal *signal);

]])

Age = {}

function Age.GetAgeSignal()
    local signal = ffi.new("AgeSignal[1]")
    age.TryGetAgeSignal(signal)
    if signal[0].succeeded then
        return true, {low = signal[0].low, high = signal[0].high}
    end
    return false, ffi.string(signal[0].error)
end
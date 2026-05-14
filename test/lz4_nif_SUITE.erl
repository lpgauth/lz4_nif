-module(lz4_nif_SUITE).

-compile([export_all, nowarn_export_all, nowarn_missing_spec, nowarn_missing_spec_all]).

-include_lib("common_test/include/ct.hrl").

all() ->
    [
        roundtrip_empty,
        roundtrip_small,
        roundtrip_repeating,
        roundtrip_random_below_dirty,
        roundtrip_random_above_dirty,
        roundtrip_large_1mb,
        compress_2_accepts_options,
        compress_rejects_non_binary,
        uncompress_rejects_non_binary,
        uncompress_rejects_bad_size_type,
        uncompress_detects_truncation,
        uncompress_detects_wrong_size,
        uncompress_rejects_garbage
    ].

init_per_suite(Config) ->
    {ok, _} = application:ensure_all_started(lz4_nif),
    Config.

end_per_suite(_Config) ->
    ok.

%%--- roundtrip tests ------------------------------------------------------

roundtrip_empty(_) ->
    roundtrip(<<>>).

roundtrip_small(_) ->
    roundtrip(<<"hello, lz4_nif">>).

roundtrip_repeating(_) ->
    %% 10k bytes of 'a' compresses dramatically.
    Bin = binary:copy(<<"a">>, 10_000),
    {ok, C} = lz4_nif:compress(Bin),
    true = byte_size(C) < byte_size(Bin) div 100,  % >>100x ratio
    {ok, D} = lz4_nif:uncompress(C, byte_size(Bin)),
    Bin = D.

roundtrip_random_below_dirty(_) ->
    %% Below the dirty-CPU threshold (20 KB). Runs inline.
    roundtrip(crypto:strong_rand_bytes(8192)).

roundtrip_random_above_dirty(_) ->
    %% Above the dirty-CPU threshold. Exercises enif_schedule_nif path.
    roundtrip(crypto:strong_rand_bytes(64 * 1024)).

roundtrip_large_1mb(_) ->
    %% Real-world-sized payload.
    roundtrip(crypto:strong_rand_bytes(1024 * 1024)).

%%--- API surface ---------------------------------------------------------

compress_2_accepts_options(_) ->
    %% Options list is reserved for future use; an empty list and any
    %% list of opaque terms should both be accepted without error.
    Bin = <<"abc">>,
    {ok, _} = lz4_nif:compress(Bin, []),
    {ok, _} = lz4_nif:compress(Bin, [hc, {level, 9}, anything_at_all]).

%%--- error paths ---------------------------------------------------------

compress_rejects_non_binary(_) ->
    {error, badarg} = lz4_nif:compress(not_a_binary).

uncompress_rejects_non_binary(_) ->
    {error, badarg} = lz4_nif:uncompress(not_a_binary, 10).

uncompress_rejects_bad_size_type(_) ->
    {ok, C} = lz4_nif:compress(<<"hello">>),
    {error, badarg} = lz4_nif:uncompress(C, not_an_integer).

uncompress_detects_truncation(_) ->
    Bin = binary:copy(<<"x">>, 1024),
    {ok, C} = lz4_nif:compress(Bin),
    Truncated = binary:part(C, 0, byte_size(C) div 2),
    {error, decompress_failed} = lz4_nif:uncompress(Truncated, byte_size(Bin)).

uncompress_detects_wrong_size(_) ->
    Bin = <<"hello, lz4">>,
    {ok, C} = lz4_nif:compress(Bin),
    %% Claim the original was bigger than it really was; the decoder
    %% should produce fewer bytes than promised and we report failure.
    {error, decompress_failed} = lz4_nif:uncompress(C, byte_size(Bin) + 100).

uncompress_rejects_garbage(_) ->
    %% Random bytes are very unlikely to be valid LZ4. With a claimed
    %% size of 100 against 4 bytes of junk input, the safe decoder
    %% bails out.
    {error, decompress_failed} = lz4_nif:uncompress(<<"junk">>, 100).

%%--- helper ---------------------------------------------------------------

roundtrip(Bin) ->
    {ok, C} = lz4_nif:compress(Bin),
    {ok, D} = lz4_nif:uncompress(C, byte_size(Bin)),
    Bin = D.

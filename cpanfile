requires 'perl', 'v5.16';
requires 'IO::Factotum', '0.05';
requires 'File::Share', '0.27';

on 'test' => sub {
    requires 'Test::More', '0.98';
    requires 'File::Temp';
};

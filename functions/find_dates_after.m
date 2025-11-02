function index_after = find_dates_after(date_list, reference_date)
    % find_dates_after - Find indices of dates in input 1 that are after input 2
    %
    % Inputs:
    %   date_list      - 1xN or Nx1 cell array, each cell is a string in 'yyyyMMdd' format
    %   reference_date - string in 'yyyyMMdd' format
    %
    % Output:
    %   index_after    - a vector containing indices of dates that are after reference_date

    % Convert date_list to a datetime array
    date_times = datetime(date_list, 'InputFormat', 'yyyyMMdd');
    
    % Convert reference_date to datetime type
    ref_date_time = datetime(reference_date, 'InputFormat', 'yyyyMMdd');
    
    % Find indices where dates are greater than reference_date
    index_after = find(date_times > ref_date_time);
end

SELECT * 
FROM (
    values
        ('BTC', 'Bitcoin', 'layer1'),
        ('ETH', 'Ethereum', 'layer1'),
        ('SOL', 'Solana', 'layer1'),
        ('BNB', 'BNB', 'layer1')
) AS t(symbol, name, category)
-- Estrutura da tabela `categoria`
CREATE TABLE IF NOT EXISTS `categoria` (
 `IDCATEGORIA` int(11) NOT NULL,
 `DESCRICAO` varchar(255) NOT NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=latin1;

-- Extraindo dados da tabela `categoria`
INSERT INTO `categoria` (`IDCATEGORIA`, `DESCRICAO`) VALUES
(1, 'Achocolatado');